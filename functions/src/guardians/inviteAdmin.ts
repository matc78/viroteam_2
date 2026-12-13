import * as admin from "firebase-admin";
import { HttpsError, type CallableRequest } from "firebase-functions/v2/https";
import { db, defineDualCallable } from "../db";
import { newUniqueInviteCode } from "../inviteCodes";
import { requireString, requireUid } from "../common";
import { brevoCallableSecrets } from "../email";
import { recomputeParentTeamIdsSafe } from "../parentTeams";
import {
  GUARDIAN_STATUS_ACTIVE,
  GUARDIAN_STATUS_PENDING,
  GUARDIAN_STATUS_REVOKED,
  INVITATION_TYPE_GUARDIAN,
  INVITE_TTL_DAYS,
  RELATION_PARENT,
  assertCanManageGuardian,
  findPendingGuardianInviteForMember,
  guardianRef,
  invitationsCol,
  isCapStatus,
  loadPendingGuardianInvite,
  memberRef,
  requireEmail,
  sendGuardianInviteEmail,
  writeGuardianAndParentLinks,
} from "./shared";


/**
 * Admin ou titulaire de fiche : révoque le lien parent (purge parentLinks).
 * Prod → v2-prod ; `revokeGuardianDev` → v2-dev.
 */
export const {
  prod: revokeGuardian,
  dev: revokeGuardianDev,
} = defineDualCallable(async (request: CallableRequest) => {
  const callerUid = requireUid(request);
  const clubId = requireString(request.data?.clubId, "clubId");
  const memberId = requireString(request.data?.memberId, "memberId");
  await assertCanManageGuardian({ clubId, memberId, uid: callerUid });

  const parentUidArg =
    typeof request.data?.parentUid === "string"
      ? request.data.parentUid.trim()
      : "";

  let parentUid = parentUidArg;
  if (!parentUid) {
    const guardiansSnap = await memberRef(clubId, memberId).collection("guardians").get();
    const occupying = guardiansSnap.docs.find((docSnap) =>
      isCapStatus(String(docSnap.data().status ?? "")),
    );
    parentUid = occupying?.id ?? "";
  }
  if (!parentUid) {
    const pendingInvite = await findPendingGuardianInviteForMember(
      clubId,
      memberId,
    );
    if (pendingInvite) {
      await pendingInvite.ref.update({
        status: "declined",
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      return { ok: true };
    }
    throw new HttpsError("not-found", "Aucun parent à révoquer");
  }

  const gRef = guardianRef(clubId, memberId, parentUid);
  const guardianSnap = await gRef.get();
  if (guardianSnap.exists) {
    await writeGuardianAndParentLinks({
      clubId,
      memberId,
      parentUid,
      relation: String(guardianSnap.data()?.relation ?? RELATION_PARENT),
      status: GUARDIAN_STATUS_REVOKED,
      invitedBy: String(guardianSnap.data()?.invitedBy ?? callerUid),
    });
    await recomputeParentTeamIdsSafe(db(), parentUid);
  }

  const invitesSnap = await invitationsCol(clubId)
    .where("memberId", "==", memberId)
    .where("status", "==", "pending")
    .get();
  const batch = db().batch();
  for (const inviteDoc of invitesSnap.docs) {
    if (inviteDoc.data().type !== INVITATION_TYPE_GUARDIAN) continue;
    batch.update(inviteDoc.ref, {
      status: "declined",
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  }
  await batch.commit();

  return { ok: true };
});

/**
 * Admin ou titulaire : change l’e-mail d’une invitation parent encore pending.
 * Prod → v2-prod ; `updateGuardianInviteEmailDev` → v2-dev.
 */
export const {
  prod: updateGuardianInviteEmail,
  dev: updateGuardianInviteEmailDev,
} = defineDualCallable(async (request: CallableRequest) => {
  const callerUid = requireUid(request);
  const clubId = requireString(request.data?.clubId, "clubId");
  const memberId = requireString(request.data?.memberId, "memberId");
  const email = requireEmail(request.data?.email);
  const invitationIdArg =
    typeof request.data?.invitationId === "string"
      ? request.data.invitationId.trim()
      : "";

  await assertCanManageGuardian({ clubId, memberId, uid: callerUid });

  const guardiansSnap = await memberRef(clubId, memberId).collection("guardians").get();
  const activeGuardian = guardiansSnap.docs.find(
    (docSnap) => String(docSnap.data().status ?? "") === GUARDIAN_STATUS_ACTIVE,
  );
  if (activeGuardian) {
    throw new HttpsError(
      "failed-precondition",
      "Impossible de changer l’e-mail d’un parent déjà connecté",
    );
  }

  const invite = await loadPendingGuardianInvite({
    clubId,
    memberId,
    invitationId: invitationIdArg || undefined,
  });

  // Révoque les guardians pending de l’ancien e-mail (sinon le slot V1 reste pris).
  for (const guardianDoc of guardiansSnap.docs) {
    if (!isCapStatus(String(guardianDoc.data().status ?? ""))) continue;
    await writeGuardianAndParentLinks({
      clubId,
      memberId,
      parentUid: guardianDoc.id,
      relation: String(guardianDoc.data().relation ?? RELATION_PARENT),
      status: GUARDIAN_STATUS_REVOKED,
      invitedBy: String(guardianDoc.data().invitedBy ?? callerUid),
    });
    await recomputeParentTeamIdsSafe(db(), guardianDoc.id);
  }

  await invite.ref.update({
    email,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  let newParentUid: string | null = null;
  try {
    const authUser = await admin.auth().getUserByEmail(email);
    newParentUid = authUser.uid;
  } catch (error) {
    const code = (error as { code?: string }).code;
    if (code !== "auth/user-not-found") {
      throw error;
    }
  }
  if (newParentUid) {
    if (newParentUid !== memberId) {
      await writeGuardianAndParentLinks({
        clubId,
        memberId,
        parentUid: newParentUid,
        relation: RELATION_PARENT,
        status: GUARDIAN_STATUS_PENDING,
        invitedBy: callerUid,
      });
    }
  }

  return { ok: true, invitationId: invite.invitationId, email };
});

/**
 * Admin ou titulaire : prolonge l’expiration d’une invitation parent pending.
 * Prod → v2-prod ; `extendGuardianInviteDev` → v2-dev.
 */
export const {
  prod: extendGuardianInvite,
  dev: extendGuardianInviteDev,
} = defineDualCallable(async (request: CallableRequest) => {
  const callerUid = requireUid(request);
  const clubId = requireString(request.data?.clubId, "clubId");
  const memberId = requireString(request.data?.memberId, "memberId");
  const invitationIdArg =
    typeof request.data?.invitationId === "string"
      ? request.data.invitationId.trim()
      : "";

  await assertCanManageGuardian({ clubId, memberId, uid: callerUid });

  const invite = await loadPendingGuardianInvite({
    clubId,
    memberId,
    invitationId: invitationIdArg || undefined,
  });

  const expiresAt = new Date();
  expiresAt.setDate(expiresAt.getDate() + INVITE_TTL_DAYS);
  const code = String(invite.data.code ?? "").trim();

  await invite.ref.update({
    expiresAt: admin.firestore.Timestamp.fromDate(expiresAt),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  return {
    ok: true,
    invitationId: invite.invitationId,
    code,
    expiresAt: expiresAt.toISOString(),
  };
});

/**
 * Admin ou titulaire : nouveau code + reset expiration (renvoyer l’invite).
 * Prod → v2-prod ; `regenerateGuardianInviteDev` → v2-dev.
 */
export const {
  prod: regenerateGuardianInvite,
  dev: regenerateGuardianInviteDev,
} = defineDualCallable(
  {
    secrets: [...brevoCallableSecrets],
    timeoutSeconds: 60,
  },
  async (request: CallableRequest) => {
  const callerUid = requireUid(request);
  const clubId = requireString(request.data?.clubId, "clubId");
  const memberId = requireString(request.data?.memberId, "memberId");
  const invitationIdArg =
    typeof request.data?.invitationId === "string"
      ? request.data.invitationId.trim()
      : "";

  const club = await assertCanManageGuardian({ clubId, memberId, uid: callerUid });

  const invite = await loadPendingGuardianInvite({
    clubId,
    memberId,
    invitationId: invitationIdArg || undefined,
  });

  const code = await newUniqueInviteCode();
  const expiresAt = new Date();
  expiresAt.setDate(expiresAt.getDate() + INVITE_TTL_DAYS);
  const now = admin.firestore.FieldValue.serverTimestamp();

  await invite.ref.update({
    code,
    expiresAt: admin.firestore.Timestamp.fromDate(expiresAt),
    sentBy: callerUid,
    sentAt: now,
    updatedAt: now,
  });

  const memberSnap = await memberRef(clubId, memberId).get();
  const member = memberSnap.exists ? memberSnap.data()! : {};
  const email = requireEmail(invite.data.email);

  await sendGuardianInviteEmail({
    clubId,
    club,
    member,
    email,
    code,
    inviteRef: invite.ref,
    callerUid,
  });

  return {
    ok: true,
    invitationId: invite.invitationId,
    code,
    expiresAt: expiresAt.toISOString(),
  };
});
