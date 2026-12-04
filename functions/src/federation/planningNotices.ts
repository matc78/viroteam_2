import * as admin from "firebase-admin";
import type { DocumentData, Firestore } from "firebase-admin/firestore";
import { HttpsError, type CallableRequest } from "firebase-functions/v2/https";
import { requireString, requireUid, stringArray, uniq } from "../common";
import { db, defineDualCallable } from "../db";
import { canManageEventLifecycleWith } from "../notifications/sendEventPush";
import { planningDeepLink } from "../notifications/deepLinks";
import { sendPushToUids } from "../notifications/send";
import { loadClubAccess, permissionDenied } from "../permissions";
import { coachFlagValue } from "../permissionsCatalog";
import { FFVB_PROVIDER } from "./ffvbUrl";
import {
  describeFederationPatch,
  federationPatchFingerprint,
  summarizeFederationChanges,
  type ExistingFederationEvent,
  type FederationChangeLine,
  type FederationEventPatch,
} from "./federationSyncUtils";

/** Sous-collection `clubs/{clubId}/planning_notices`. */
export const PLANNING_NOTICES_COLLECTION = "planning_notices";

/**
 * Destinataires qui n'ont pas encore traité la notice. Seul champ interrogé
 * par les clients (`array-contains`) : retiré à l'acquittement, vidé à la
 * clôture — une notice traitée ne pèse plus dans les requêtes.
 */
export const PENDING_MEMBER_IDS_FIELD = "pendingMemberIds";

export const PlanningNoticeKinds = {
  applied: "ffvb_applied",
  restore: "ffvb_restore",
} as const;

export type PlanningNoticeKind =
  (typeof PlanningNoticeKinds)[keyof typeof PlanningNoticeKinds];

/** Id déterministe (kind + event + empreinte du patch) : une notice par modif. */
export function planningNoticeId(
  kind: PlanningNoticeKind,
  eventId: string,
  patch: FederationEventPatch,
): string {
  return `${kind}_${eventId}_${federationPatchFingerprint(patch)}`;
}

/** Minuit UTC d'une date `YYYY-MM-DD` (champ `date` des events). */
function utcMidnight(dateIso: string): admin.firestore.Timestamp {
  const [year, month, day] = dateIso.split("-").map(Number);
  return admin.firestore.Timestamp.fromDate(new Date(Date.UTC(year, month - 1, day)));
}

/** Champs Firestore d'un patch fédé (date reconvertie en minuit UTC). */
export function federationPatchToFirestore(
  patch: FederationEventPatch,
): Record<string, unknown> {
  const data: Record<string, unknown> = {};
  if (patch.dateIso) data.date = utcMidnight(patch.dateIso);
  if (patch.dateId) data.dateId = patch.dateId;
  if (patch.startTime) data.startTime = patch.startTime;
  if (patch.matchVenue) data.matchVenue = patch.matchVenue;
  if (patch.location) data.location = patch.location;
  if (patch.opponentName) data.opponentName = patch.opponentName;
  if (patch.score) data.score = patch.score;
  return data;
}

/** Payload `pendingPatch` stocké sur la notice / l’event. */
export function patchToNoticePending(
  patch: FederationEventPatch,
): Record<string, unknown> {
  const data: Record<string, unknown> = {};
  if (patch.dateIso) data.dateIso = patch.dateIso;
  if (patch.dateId) data.dateId = patch.dateId;
  if (patch.startTime) data.startTime = patch.startTime;
  if (patch.matchVenue) data.matchVenue = patch.matchVenue;
  if (patch.location) data.location = patch.location;
  if (patch.opponentName) data.opponentName = patch.opponentName;
  if (patch.score) data.score = patch.score;
  return data;
}

/** Réécrit un pendingPatch Firestore en FederationEventPatch. */
export function noticePendingToPatch(
  raw: unknown,
): FederationEventPatch | null {
  if (!raw || typeof raw !== "object") return null;
  const data = raw as Record<string, unknown>;
  const patch: FederationEventPatch = {};
  if (typeof data.dateIso === "string") patch.dateIso = data.dateIso;
  if (typeof data.dateId === "string") patch.dateId = data.dateId;
  if (typeof data.startTime === "string") patch.startTime = data.startTime;
  if (data.matchVenue === "home" || data.matchVenue === "away") {
    patch.matchVenue = data.matchVenue;
  }
  if (typeof data.location === "string") patch.location = data.location;
  if (typeof data.opponentName === "string") patch.opponentName = data.opponentName;
  if (data.score && typeof data.score === "object") {
    const score = data.score as Record<string, unknown>;
    if (typeof score.us === "number" && typeof score.them === "number") {
      patch.score = {
        us: score.us,
        them: score.them,
        sets: stringArray(score.sets),
        ...(score.forfeit === "us" || score.forfeit === "them"
          ? { forfeit: score.forfeit }
          : {}),
      };
    }
  }
  return Object.keys(patch).length > 0 ? patch : null;
}

function formatDateIdFr(dateId: string | null | undefined): string | null {
  if (!dateId || dateId.length !== 8) return dateId ?? null;
  return `${dateId.slice(6, 8)}/${dateId.slice(4, 6)}/${dateId.slice(0, 4)}`;
}

/** Affinage des libellés date pour l’UI (JJ/MM/AAAA). */
export function humanizeFederationChanges(
  changes: FederationChangeLine[],
): FederationChangeLine[] {
  return changes.map((change) => {
    if (change.field !== "date") return change;
    return {
      ...change,
      from: formatDateIdFr(change.from),
      to: formatDateIdFr(change.to),
    };
  });
}

type WriteNoticeParams = {
  firestore: Firestore;
  clubId: string;
  teamId: string;
  eventId: string;
  matchCode: string;
  kind: PlanningNoticeKind;
  current: ExistingFederationEvent;
  patch: FederationEventPatch;
  recipientMemberIds: string[];
  opponentName?: string | null;
};

function noticesCollection(firestore: Firestore, clubId: string) {
  return firestore
    .collection("clubs")
    .doc(clubId)
    .collection(PLANNING_NOTICES_COLLECTION);
}

/**
 * Émet une notice planning (id déterministe sur l'empreinte du patch), dans
 * une transaction :
 * - absente → créée ;
 * - déjà émise et close (`resolvedAt`), ou « modif appliquée » qui revient
 *   (la fédé est repassée par cette valeur) → rouverte pour tous les
 *   destinataires (acquittements remis à zéro, push à refaire) ;
 * - « rétablir » encore ouverte (reprise après échec) → laissée telle quelle.
 *
 * `needsPush` : aucune push n'a encore été confirmée pour cette émission
 * (`pushedAt` absent). L'appelant pousse puis appelle [markNoticePushed] :
 * au pire une push en double après un crash, jamais une push perdue.
 */
export async function upsertPlanningNotice(
  params: WriteNoticeParams,
): Promise<{
  noticeId: string;
  summary: string;
  changes: FederationChangeLine[];
  needsPush: boolean;
}> {
  const changes = humanizeFederationChanges(
    describeFederationPatch(params.current, params.patch),
  );
  const summary = summarizeFederationChanges(changes);
  const noticeId = planningNoticeId(params.kind, params.eventId, params.patch);
  const ref = noticesCollection(params.firestore, params.clubId).doc(noticeId);
  const recipients = uniq(params.recipientMemberIds.filter(Boolean));
  const timestamp = admin.firestore.FieldValue.serverTimestamp();

  // Émission (ou réémission) : destinataires remis en attente.
  const emission = {
    kind: params.kind,
    eventId: params.eventId,
    teamId: params.teamId,
    teamIds: [params.teamId],
    externalMatchId: params.matchCode,
    changes,
    summary,
    ...(params.kind === PlanningNoticeKinds.restore
      ? { pendingPatch: patchToNoticePending(params.patch) }
      : {}),
    recipientMemberIds: recipients,
    [PENDING_MEMBER_IDS_FIELD]: recipients,
    opponentName: params.opponentName ?? null,
    ackedBy: {},
    // Date d'émission : une notice rouverte remonte en tête de liste.
    createdAt: timestamp,
    updatedAt: timestamp,
  };

  const needsPush = await params.firestore.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    if (!snap.exists) {
      tx.create(ref, emission);
      return true;
    }
    const data = snap.data() ?? {};
    const reopen =
      Boolean(data.resolvedAt) || params.kind === PlanningNoticeKinds.applied;
    if (!reopen) return !data.pushedAt;
    tx.set(ref, {
      ...emission,
      resolvedAt: admin.firestore.FieldValue.delete(),
      resolvedBy: admin.firestore.FieldValue.delete(),
      pushedAt: admin.firestore.FieldValue.delete(),
    }, { merge: true });
    return true;
  });
  return { noticeId, summary, changes, needsPush };
}

/** Note qu'une push a bien été envoyée pour l'émission courante de la notice. */
export async function markNoticePushed(params: {
  firestore: Firestore;
  clubId: string;
  noticeId: string;
}): Promise<void> {
  await noticesCollection(params.firestore, params.clubId)
    .doc(params.noticeId)
    .update({ pushedAt: admin.firestore.FieldValue.serverTimestamp() });
}

/**
 * Destinataires d'une offre de rétablissement : les coachs de l'équipe si le
 * club leur laisse gérer le planning (`canCreateEvents`), plus les admins du
 * club (index d'audience `adminIds`) — jamais personne pour une équipe sans
 * coach.
 */
export async function restoreOfferRecipients(
  firestore: Firestore,
  clubId: string,
  teamId: string,
): Promise<string[]> {
  const clubRef = firestore.collection("clubs").doc(clubId);
  const [clubSnap, teamSnap] = await Promise.all([
    clubRef.get(),
    clubRef.collection("teams").doc(teamId).get(),
  ]);
  const club = clubSnap.data() ?? {};
  const coachIds = coachFlagValue(club.coachPermissions, "canCreateEvents")
    ? stringArray(teamSnap.data()?.coachIds)
    : [];
  return uniq([...coachIds, ...stringArray(club.adminIds)]);
}

/**
 * Clôt les notices « rétablir » encore ouvertes d'un événement (match rétabli,
 * proposition périmée ou remplacée par une plus récente) : elles disparaissent
 * pour tous les destinataires.
 */
export async function resolveRestoreNotices(params: {
  firestore: Firestore;
  clubId: string;
  eventId: string;
  exceptNoticeId?: string;
  resolvedBy?: string | null;
}): Promise<number> {
  const snap = await noticesCollection(params.firestore, params.clubId)
    .where("eventId", "==", params.eventId)
    .get();
  const open = snap.docs.filter((doc) => {
    const data = doc.data();
    return (
      doc.id !== params.exceptNoticeId &&
      data.kind === PlanningNoticeKinds.restore &&
      !data.resolvedAt
    );
  });
  await Promise.all(
    open.map((doc) =>
      doc.ref.update({
        resolvedAt: admin.firestore.FieldValue.serverTimestamp(),
        resolvedBy: params.resolvedBy ?? null,
        [PENDING_MEMBER_IDS_FIELD]: [],
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      }),
    ),
  );
  return open.length;
}

/** Push dédiée « rétablir le match FFVB » aux coachs destinataires. */
export async function pushRestoreOffer(params: {
  firestore: Firestore;
  clubId: string;
  eventId: string;
  eventData: DocumentData;
  recipientUids: string[];
  summary: string;
}): Promise<void> {
  const uids = uniq(params.recipientUids.filter(Boolean));
  if (uids.length === 0) return;
  const title = "Match FFVB modifié";
  const body = `${params.summary}. Tu peux le rétablir dans le planning.`;
  await sendPushToUids({
    firestore: params.firestore,
    uids,
    payload: {
      title,
      body,
      preferenceKey: "events",
      data: {
        type: "ffvb_restore_offer",
        clubId: params.clubId,
        eventId: params.eventId,
        link: planningDeepLink(
          params.clubId,
          String(params.eventData.dateId ?? ""),
          { eventId: params.eventId },
        ),
      },
    },
  });
}

/** Charge les coach uids d’une équipe. */
export async function teamCoachMemberIds(
  firestore: Firestore,
  clubId: string,
  teamId: string,
): Promise<string[]> {
  const snap = await firestore
    .collection("clubs")
    .doc(clubId)
    .collection("teams")
    .doc(teamId)
    .get();
  return uniq(stringArray(snap.data()?.coachIds));
}

async function handleAcknowledgePlanningNotice(request: CallableRequest) {
  const uid = requireUid(request);
  const data = (request.data ?? {}) as Record<string, unknown>;
  const clubId = requireString(data.clubId, "clubId");
  const noticeId = requireString(data.noticeId, "noticeId");

  const ref = noticesCollection(db(), clubId).doc(noticeId);
  const snap = await ref.get();
  if (!snap.exists) throw new HttpsError("not-found", "Notice introuvable");
  const notice = snap.data()!;
  const recipients = stringArray(notice.recipientMemberIds);
  if (!recipients.includes(uid)) {
    throw new HttpsError("permission-denied", "Cette notice ne t’est pas destinée");
  }
  await ref.update({
    [`ackedBy.${uid}`]: admin.firestore.FieldValue.serverTimestamp(),
    [PENDING_MEMBER_IDS_FIELD]: admin.firestore.FieldValue.arrayRemove(uid),
  });
  return { ok: true };
}

async function handleRestoreFederationEvent(request: CallableRequest) {
  const uid = requireUid(request);
  const data = (request.data ?? {}) as Record<string, unknown>;
  const clubId = requireString(data.clubId, "clubId");
  const eventId = requireString(data.eventId, "eventId");
  const noticeId =
    typeof data.noticeId === "string" && data.noticeId.trim()
      ? data.noticeId.trim()
      : null;

  const firestore = db();
  const eventRef = firestore.collection("clubs").doc(clubId).collection("events").doc(eventId);
  const access = await loadClubAccess(clubId, uid);

  if (noticeId) {
    const noticeSnap = await noticesCollection(firestore, clubId).doc(noticeId).get();
    if (noticeSnap.exists && String(noticeSnap.data()?.eventId ?? "") !== eventId) {
      throw new HttpsError("invalid-argument", "Notice et événement incompatibles");
    }
  }

  // Transaction : une synchro concurrente ne peut pas reproposer un patch
  // sur un match qu'on est en train de rétablir.
  await firestore.runTransaction(async (tx) => {
    const eventSnap = await tx.get(eventRef);
    if (!eventSnap.exists) throw new HttpsError("not-found", "Événement introuvable");
    const event = eventSnap.data()!;
    // Mêmes acteurs que l'édition d'un événement (règle `staffEventUpdateOk`).
    if (!canManageEventLifecycleWith(access, event)) {
      throw permissionDenied(
        "Réservé aux responsables du planning ou aux coachs autorisés",
      );
    }
    if (event.source !== FFVB_PROVIDER) {
      throw new HttpsError("failed-precondition", "Ce n’est pas un match importé");
    }
    if (event.canceled !== true) {
      throw new HttpsError("failed-precondition", "Le match n’est pas annulé");
    }

    // Seule la proposition portée par l'event fait foi : c'est la dernière
    // de la synchro (une notice peut être périmée ou close).
    const pendingRaw =
      event.federationPendingChange &&
      typeof event.federationPendingChange === "object"
        ? (event.federationPendingChange as Record<string, unknown>)
        : null;
    const patch = noticePendingToPatch(pendingRaw?.patch);

    tx.update(eventRef, {
      ...(patch ? federationPatchToFirestore(patch) : {}),
      canceled: false,
      // Auteur du rétablissement : exclu de la push `event_restored`
      // (écriture Admin SDK, sans uid côté trigger).
      restoredBy: uid,
      federationPendingChange: admin.firestore.FieldValue.delete(),
    });
  });

  // Match rétabli : plus rien à proposer, pour aucun coach.
  await resolveRestoreNotices({
    firestore,
    clubId,
    eventId,
    resolvedBy: uid,
  });

  return { ok: true };
}

export const {
  prod: acknowledgePlanningNotice,
  dev: acknowledgePlanningNoticeDev,
} = defineDualCallable(handleAcknowledgePlanningNotice);

export const {
  prod: restoreFederationEvent,
  dev: restoreFederationEventDev,
} = defineDualCallable(handleRestoreFederationEvent);
