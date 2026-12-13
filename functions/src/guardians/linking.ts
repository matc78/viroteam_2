import * as admin from "firebase-admin";
import { HttpsError, type CallableRequest } from "firebase-functions/v2/https";
import type { DocumentData } from "firebase-admin/firestore";
import { db, defineDualCallable } from "../db";
import { newUniqueInviteCode } from "../inviteCodes";
import {
  normalizeEmail,
  requireString,
  requireUid,
  requireVerifiedEmail,
} from "../common";
import {
  brevoCallableSecrets,
  buildGuyEmail,
  clubLogoUrlFromData,
  resolveAuthEmail,
  trySendGuyTransactionalEmail,
} from "../email";
import { ServerAnalyticsEvents, captureClubEvent } from "../analytics";
import { recomputeParentTeamIdsSafe } from "../parentTeams";
import {
  GUARDIAN_STATUS_ACTIVE,
  GUARDIAN_STATUS_PENDING,
  INVITATION_TYPE_GUARDIAN,
  INVITE_TTL_DAYS,
  MAX_ACTIVE_GUARDIANS_PER_MEMBER,
  RELATION_PARENT,
  assertCanManageGuardian,
  clubRef,
  countGuardiansOccupyingSlot,
  guardianRef,
  invitationsCol,
  isCapStatus,
  memberRef,
  requireEmail,
  sendGuardianInviteEmail,
  writeGuardianAndParentLinks,
} from "./shared";


/**
 * Admin ou titulaire de fiche : invite un parent (plafond V1 = 1).
 * Prod → v2-prod ; `inviteGuardianDev` → v2-dev.
 */
export const {
  prod: inviteGuardian,
  dev: inviteGuardianDev,
} = defineDualCallable(
  {
    secrets: [...brevoCallableSecrets],
    timeoutSeconds: 60,
  },
  async (request: CallableRequest) => {
  const callerUid = requireUid(request);
  const clubId = requireString(request.data?.clubId, "clubId");
  const memberId = requireString(request.data?.memberId, "memberId");
  const email = requireEmail(request.data?.email);
  const relation = RELATION_PARENT;

  const club = await assertCanManageGuardian({
    clubId,
    memberId,
    uid: callerUid,
  });

  const memberSnap = await memberRef(clubId, memberId).get();
  if (!memberSnap.exists) {
    throw new HttpsError("not-found", "Fiche membre introuvable");
  }
  const member = memberSnap.data()!;

  let existingParentUid: string | null = null;
  try {
    const authUser = await admin.auth().getUserByEmail(email);
    existingParentUid = authUser.uid;
  } catch (error) {
    const code = (error as { code?: string }).code;
    if (code !== "auth/user-not-found") {
      throw error;
    }
  }

  if (existingParentUid && existingParentUid === memberId) {
    throw new HttpsError(
      "failed-precondition",
      "Impossible de lier un adulte à sa propre fiche",
    );
  }

  const inviteRef = invitationsCol(clubId).doc();
  const code = await newUniqueInviteCode();
  const expiresAt = new Date();
  expiresAt.setDate(expiresAt.getDate() + INVITE_TTL_DAYS);
  const now = admin.firestore.FieldValue.serverTimestamp();

  // Plafond compté et invitation écrite dans la même transaction : deux
  // invitations simultanées ne peuvent pas dépasser le plafond.
  await db().runTransaction(async (tx) => {
    const occupying = await countGuardiansOccupyingSlot(clubId, memberId, { tx });
    if (occupying >= MAX_ACTIVE_GUARDIANS_PER_MEMBER) {
      throw new HttpsError(
        "failed-precondition",
        "Un parent est déjà lié ou invité pour cet enfant",
      );
    }
    tx.set(inviteRef, {
      type: INVITATION_TYPE_GUARDIAN,
      memberId,
      email,
      relation,
      status: "pending",
      code,
      sentBy: callerUid,
      sentAt: now,
      expiresAt: admin.firestore.Timestamp.fromDate(expiresAt),
      clubName: String(club.name ?? ""),
      clubSport: String(club.sport ?? ""),
    });
  });

  if (existingParentUid) {
    try {
      await writeGuardianAndParentLinks({
        clubId,
        memberId,
        parentUid: existingParentUid,
        relation,
        status: GUARDIAN_STATUS_PENDING,
        invitedBy: callerUid,
      });
    } catch (error) {
      // Seul cas attendu : le compte parent existe dans Auth mais n'a pas
      // encore de profil `users/{uid}` (`failed-precondition` levé par
      // writeGuardianAndParentLinks, transaction annulée). L'invitation seule
      // suffit : linkGuardian activera les deux faces à la connexion.
      const missingParentProfile =
        error instanceof HttpsError && error.code === "failed-precondition";
      if (!missingParentProfile) {
        // Erreur transitoire : on retire l'invitation pour que le plafond ne
        // bloque pas la relance, puis on remonte l'erreur.
        await inviteRef.delete().catch((cleanupError) => {
          console.error("inviteGuardian: nettoyage invitation échoué", {
            clubId,
            invitationId: inviteRef.id,
            cleanupError,
          });
        });
        throw error;
      }
    }
  }

  await sendGuardianInviteEmail({
    clubId,
    club,
    member,
    email,
    code,
    inviteRef,
    callerUid,
  });
  await captureClubEvent({
    clubId,
    event: ServerAnalyticsEvents.invitationSent,
    properties: { kind: "guardian", account_exists: Boolean(existingParentUid) },
  });

  return {
    ok: true,
    invitationId: inviteRef.id,
    code,
    expiresAt: expiresAt.toISOString(),
    accountExists: Boolean(existingParentUid),
  };
});

async function findPendingGuardianInvitation(params: {
  clubId?: string;
  invitationId?: string;
  email: string;
}): Promise<{ clubId: string; invitationId: string; data: DocumentData }> {
  if (params.clubId && params.invitationId) {
    const snap = await invitationsCol(params.clubId).doc(params.invitationId).get();
    if (!snap.exists) {
      throw new HttpsError("not-found", "Invitation introuvable");
    }
    return { clubId: params.clubId, invitationId: snap.id, data: snap.data()! };
  }

  const snap = await db()
    .collectionGroup("invitations")
    .where("email", "==", params.email)
    .where("status", "==", "pending")
    .get();
  const matches = snap.docs.filter(
    (docSnap) => docSnap.data().type === INVITATION_TYPE_GUARDIAN,
  );
  if (matches.length === 0) {
    throw new HttpsError("not-found", "Aucune invitation parent en attente");
  }
  matches.sort((a, b) => {
    const aExp = (a.data().expiresAt as admin.firestore.Timestamp | undefined)
      ?.toMillis?.() ?? 0;
    const bExp = (b.data().expiresAt as admin.firestore.Timestamp | undefined)
      ?.toMillis?.() ?? 0;
    return bExp - aExp;
  });
  const match = matches[0]!;
  const clubId = match.ref.parent.parent?.id;
  if (!clubId) {
    throw new HttpsError("not-found", "Invitation introuvable");
  }
  return { clubId, invitationId: match.id, data: match.data() };
}

/**
 * Adulte connecté : active le lien guardian + parentLinks (les deux faces).
 * Prod → v2-prod ; `linkGuardianDev` → v2-dev.
 */
export const {
  prod: linkGuardian,
  dev: linkGuardianDev,
} = defineDualCallable(
  {
    secrets: [...brevoCallableSecrets],
    timeoutSeconds: 60,
  },
  async (request: CallableRequest) => {
  const parentUid = requireUid(request);
  const tokenEmail = request.auth?.token?.email;
  if (typeof tokenEmail !== "string" || !tokenEmail.trim()) {
    throw new HttpsError(
      "failed-precondition",
      "E-mail du compte introuvable — reconnecte-toi avec un compte e-mail",
    );
  }
  requireVerifiedEmail(request);
  const email = normalizeEmail(tokenEmail);

  const clubIdArg =
    typeof request.data?.clubId === "string" ? request.data.clubId.trim() : "";
  const invitationIdArg =
    typeof request.data?.invitationId === "string"
      ? request.data.invitationId.trim()
      : "";

  const invitation = await findPendingGuardianInvitation({
    clubId: clubIdArg || undefined,
    invitationId: invitationIdArg || undefined,
    email,
  });

  const inviteEmail = normalizeEmail(String(invitation.data.email ?? ""));
  if (inviteEmail !== email) {
    throw new HttpsError(
      "permission-denied",
      "Cette invitation ne correspond pas à ton e-mail",
    );
  }
  if (invitation.data.type !== INVITATION_TYPE_GUARDIAN) {
    throw new HttpsError("failed-precondition", "Invitation parent invalide");
  }
  if (invitation.data.status !== "pending") {
    throw new HttpsError("failed-precondition", "Invitation déjà traitée");
  }

  const expiresAt = invitation.data.expiresAt as admin.firestore.Timestamp | undefined;
  if (expiresAt && expiresAt.toDate().getTime() < Date.now()) {
    throw new HttpsError("failed-precondition", "Invitation expirée");
  }

  const memberId = String(invitation.data.memberId ?? "").trim();
  if (!memberId) {
    throw new HttpsError("failed-precondition", "Fiche enfant manquante");
  }

  const memberSnap = await memberRef(invitation.clubId, memberId).get();
  if (!memberSnap.exists) {
    throw new HttpsError("not-found", "Fiche membre introuvable");
  }
  const memberData = memberSnap.data()!;
  // Fiche liée : son id est l'uid du compte (une seule clé membre).
  if (parentUid === memberId) {
    throw new HttpsError(
      "failed-precondition",
      "Impossible de lier un adulte à sa propre fiche",
    );
  }

  const occupying = await countGuardiansOccupyingSlot(
    invitation.clubId,
    memberId,
    { excludeInvitationId: invitation.invitationId },
  );
  const existingGuardian = await guardianRef(
    invitation.clubId,
    memberId,
    parentUid,
  ).get();
  const alreadyPendingForCaller =
    existingGuardian.exists &&
    isCapStatus(String(existingGuardian.data()?.status ?? ""));
  // L’invitation courante ne compte pas (excludeInvitationId). Un autre
  // guardian active/pending, ou une autre invite, bloque toujours.
  if (occupying >= MAX_ACTIVE_GUARDIANS_PER_MEMBER && !alreadyPendingForCaller) {
    throw new HttpsError(
      "failed-precondition",
      "Un parent est déjà lié pour cet enfant",
    );
  }

  const invitedBy = String(invitation.data.sentBy ?? "");
  await writeGuardianAndParentLinks({
    clubId: invitation.clubId,
    memberId,
    parentUid,
    relation: String(invitation.data.relation ?? RELATION_PARENT),
    status: GUARDIAN_STATUS_ACTIVE,
    invitedBy,
  });

  // Le parent ne voit que les équipes de ses enfants : recalcul serveur.
  await recomputeParentTeamIdsSafe(db(), parentUid);

  await invitationsCol(invitation.clubId).doc(invitation.invitationId).update({
    status: "accepted",
    acceptedAt: admin.firestore.FieldValue.serverTimestamp(),
    acceptedBy: parentUid,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  // Soft-fail : confirmation à l’inviteur.
  if (invitedBy) {
    const inviterEmail = await resolveAuthEmail(invitedBy);
    if (inviterEmail) {
      const clubSnap = await clubRef(invitation.clubId).get();
      const club = clubSnap.data() ?? {};
      const clubName =
        String(club.name ?? invitation.data.clubName ?? "").trim() || "ton club";
      let parentDisplayName = "";
      try {
        const parentUser = await admin.auth().getUser(parentUid);
        parentDisplayName =
          parentUser.displayName?.trim() ||
          parentUser.email?.split("@")[0] ||
          "";
      } catch {
        parentDisplayName = email.split("@")[0] ?? "";
      }
      const childFirstName = String(memberData.firstName ?? "").trim();
      await trySendGuyTransactionalEmail({
        toEmail: inviterEmail,
        email: buildGuyEmail({
          kind: "inviteAcceptedGuardian",
          clubId: invitation.clubId,
          clubName,
          clubLogoUrl: clubLogoUrlFromData(club as Record<string, unknown>),
          parentDisplayName,
          childFirstName,
        }),
        context: `invite-accepted-guardian ${invitation.clubId}`,
      });
    }
  }

  await captureClubEvent({
    clubId: invitation.clubId,
    event: ServerAnalyticsEvents.guardianLinked,
  });

  return { ok: true, clubId: invitation.clubId, memberId };
});
