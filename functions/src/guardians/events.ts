import * as admin from "firebase-admin";
import { HttpsError, type CallableRequest } from "firebase-functions/v2/https";
import { defineDualCallable } from "../db";
import { requireString, requireUid, stringArray } from "../common";
import { loadClubAccess, permissionDenied } from "../permissions";
import { isSafeMemberMapKey, staffRsvpTargetDecision } from "../eventRsvpUtils";
import { ServerAnalyticsEvents, captureClubEvent } from "../analytics";
import { RSVP_VALUES, assertCanActForMember, clubRef, memberRef } from "./shared";


/**
 * Droit `manageEvents`, ou coach d'une équipe de l'événement si le club active
 * `canEditMemberRsvp` (jamais sur un événement « tout le club »).
 */
async function assertCanEditMemberRsvpAsStaff(
  clubId: string,
  uid: string,
  event: Record<string, unknown>,
  targetMemberId: string,
): Promise<void> {
  const access = await loadClubAccess(clubId, uid);
  const canManageEvents = access.can("manageEvents");
  const coachAllowed =
    event.allTeams !== true &&
    access.coachCan("canEditMemberRsvp") &&
    access.coachesAnyTeam(stringArray(event.teamIds));
  if (!canManageEvents && !coachAllowed) {
    throw permissionDenied("Tu n’as pas le droit de modifier les réponses des joueurs");
  }
  // Cible : fiche existante, convoquée ; pour un coach, dans une de ses équipes.
  const targetSnap = await memberRef(clubId, targetMemberId).get();
  const decision = staffRsvpTargetDecision({
    event,
    targetMemberId,
    targetExists: targetSnap.exists,
    targetTeamIds: stringArray(targetSnap.data()?.teamIds),
    canManageEvents,
    coachTeamIds: access.coachTeamIds,
  });
  if (!decision.ok) {
    throw new HttpsError(decision.code, decision.reason);
  }
}

/**
 * RSVP pour soi, un enfant lié, ou (droit `manageEvents` / coach autorisé de
 * l'événement) un autre membre.
 * Prod → v2-prod ; `setEventRsvpDev` → v2-dev.
 */
export const {
  prod: setEventRsvp,
  dev: setEventRsvpDev,
} = defineDualCallable(async (request: CallableRequest) => {
  const uid = requireUid(request);
  const clubId = requireString(request.data?.clubId, "clubId");
  const eventId = requireString(request.data?.eventId, "eventId");
  const memberId = requireString(request.data?.memberId, "memberId");
  // Clé de map : un « . » créerait un chemin imbriqué (`rsvp.a.b`).
  if (!isSafeMemberMapKey(memberId)) {
    throw new HttpsError("invalid-argument", "memberId invalide");
  }
  const value = String(request.data?.value ?? "").trim();
  if (!RSVP_VALUES.has(value)) {
    throw new HttpsError("invalid-argument", "Réponse RSVP invalide");
  }

  const eventRef = clubRef(clubId).collection("events").doc(eventId);
  const eventSnap = await eventRef.get();
  if (!eventSnap.exists) {
    throw new HttpsError("not-found", "Événement introuvable");
  }
  if (eventSnap.get("canceled") === true) {
    throw new HttpsError("failed-precondition", "Événement annulé");
  }

  let forChild = false;
  let via: "callable" | "staff" = "callable";
  try {
    const result = await assertCanActForMember({
      clubId,
      memberId,
      uid,
      permission: "canRsvp",
    });
    forChild = result.forChild;
  } catch (error) {
    if (!(error instanceof HttpsError) || error.code !== "permission-denied") {
      throw error;
    }
    await assertCanEditMemberRsvpAsStaff(clubId, uid, eventSnap.data() ?? {}, memberId);
    via = "staff";
  }

  // Première réponse : écrite une fois, jamais réécrite (changer d'avis ne
  // rend pas plus lent).
  const existingFirstAt = eventSnap.get("rsvpFirstAt");
  const hasFirstAt =
    existingFirstAt != null &&
    typeof existingFirstAt === "object" &&
    existingFirstAt[memberId] != null;
  await eventRef.update({
    [`rsvp.${memberId}`]: value,
    [`rsvpUpdatedAt.${memberId}`]:
      admin.firestore.FieldValue.serverTimestamp(),
    ...(hasFirstAt
      ? {}
      : { [`rsvpFirstAt.${memberId}`]: admin.firestore.FieldValue.serverTimestamp() }),
    rsvpLastActorUid: uid,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });
  // Le trigger events ignore les écritures serveur : la réponse est comptée ici.
  await captureClubEvent({
    clubId,
    event: ServerAnalyticsEvents.rsvpSet,
    properties: { status: value, for_child: forChild, via },
  });

  return { ok: true };
});

/**
 * Marque un événement « vu » pour soi ou un enfant lié (clé events.seenAt[memberId]).
 * Idempotent : la première vue est conservée. Pas d'`updatedAt` (suivi silencieux).
 * Prod → v2-prod ; `markEventSeenDev` → v2-dev.
 */
export const {
  prod: markEventSeen,
  dev: markEventSeenDev,
} = defineDualCallable(async (request: CallableRequest) => {
  const uid = requireUid(request);
  const clubId = requireString(request.data?.clubId, "clubId");
  const eventId = requireString(request.data?.eventId, "eventId");
  const memberId = requireString(request.data?.memberId, "memberId");
  if (!isSafeMemberMapKey(memberId)) {
    throw new HttpsError("invalid-argument", "memberId invalide");
  }

  await assertCanActForMember({
    clubId,
    memberId,
    uid,
    permission: "canRsvp",
  });

  const eventRef = clubRef(clubId).collection("events").doc(eventId);
  const eventSnap = await eventRef.get();
  if (!eventSnap.exists) {
    throw new HttpsError("not-found", "Événement introuvable");
  }
  const seenAt = eventSnap.get("seenAt");
  if (seenAt && typeof seenAt === "object" && seenAt[memberId] != null) {
    return { ok: true };
  }

  await eventRef.update({
    [`seenAt.${memberId}`]: admin.firestore.FieldValue.serverTimestamp(),
  });

  return { ok: true };
});
