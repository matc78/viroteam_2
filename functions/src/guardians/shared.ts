import * as admin from "firebase-admin";
import { HttpsError } from "firebase-functions/v2/https";
import type { DocumentData, DocumentReference } from "firebase-admin/firestore";
import { db } from "../db";
import {
  normalizeEmail,
  parseParentLinks,
  requireString,
  type ParentLink,
} from "../common";
import { loadClubAccess } from "../permissions";
import {
  buildGuyEmail,
  buildJoinUrl,
  clubLogoUrlFromData,
  configuredAppStoreUrl,
  configuredPlayStoreUrl,
  trySendGuyTransactionalEmail,
} from "../email";

export const MAX_ACTIVE_GUARDIANS_PER_MEMBER = 1;
export const INVITE_TTL_DAYS = 7;

export const GUARDIAN_STATUS_PENDING = "pending";
export const GUARDIAN_STATUS_ACTIVE = "active";
export const GUARDIAN_STATUS_REVOKED = "revoked";
export const INVITATION_TYPE_GUARDIAN = "guardian";
export const RELATION_PARENT = "parent";
export const RSVP_VALUES = new Set(["yes", "maybe", "no"]);

type GuardianPermissions = {
  canView: boolean;
  canRsvp: boolean;
  canPay: boolean;
};

export function requireEmail(value: unknown, name = "email"): string {
  const email = normalizeEmail(requireString(value, name));
  if (!email.includes("@")) {
    throw new HttpsError("invalid-argument", "E-mail invalide");
  }
  return email;
}


export function clubRef(clubId: string) {
  return db().collection("clubs").doc(clubId);
}

export function memberRef(clubId: string, memberId: string) {
  return clubRef(clubId).collection("members").doc(memberId);
}

export function guardianRef(clubId: string, memberId: string, parentUid: string) {
  return memberRef(clubId, memberId).collection("guardians").doc(parentUid);
}

export function invitationsCol(clubId: string) {
  return clubRef(clubId).collection("invitations");
}

export function userRef(uid: string) {
  return db().collection("users").doc(uid);
}

function upsertParentLink(links: ParentLink[], next: ParentLink): ParentLink[] {
  const without = links.filter(
    (link) => !(link.clubId === next.clubId && link.memberId === next.memberId),
  );
  return [...without, next];
}

function parentClubIdsFromLinks(links: ParentLink[]): string[] {
  return [...new Set(links.filter((link) => link.status === GUARDIAN_STATUS_ACTIVE).map((link) => link.clubId))];
}

/**
 * Droit `manageMembers`, ou titulaire de la fiche membre cible.
 * Retourne les données du club.
 */
export async function assertCanManageGuardian(params: {
  clubId: string;
  memberId: string;
  uid: string;
}): Promise<DocumentData> {
  const access = await loadClubAccess(params.clubId, params.uid);
  if (access.can("manageMembers")) return access.club;

  const memberSnap = await memberRef(params.clubId, params.memberId).get();
  if (!memberSnap.exists) {
    throw new HttpsError("not-found", "Fiche membre introuvable");
  }
  // Une seule clé membre : la fiche d'un compte vit à members/{uid}.
  if (params.memberId === params.uid) return access.club;

  throw new HttpsError(
    "permission-denied",
    "Réservé au responsable des membres ou au titulaire de la fiche",
  );
}

/** Retire le lien parent↔enfant du profil user (pas de soft-status). */
function removeParentLink(
  links: ParentLink[],
  clubId: string,
  memberId: string,
): ParentLink[] {
  return links.filter(
    (link) => !(link.clubId === clubId && link.memberId === memberId),
  );
}

function guardianPermissions(data: DocumentData | undefined): GuardianPermissions {
  const raw = (data?.permissions as Record<string, unknown> | undefined) ?? {};
  return {
    canView: raw.canView !== false,
    canRsvp: raw.canRsvp !== false,
    canPay: raw.canPay !== false,
  };
}

/**
 * Vérifie que l’appelant agit pour sa propre fiche ou comme parent active.
 * Retourne `forChild` à true quand il agit comme parent.
 */
export async function assertCanActForMember(params: {
  clubId: string;
  memberId: string;
  uid: string;
  permission: "canRsvp" | "canPay";
}): Promise<{ forChild: boolean }> {
  // Sa propre fiche : members/{uid}, qui doit exister.
  if (params.memberId === params.uid) {
    const ownSnap = await memberRef(params.clubId, params.uid).get();
    if (ownSnap.exists) return { forChild: false };
  }

  const snap = await guardianRef(params.clubId, params.memberId, params.uid).get();
  if (!snap.exists) {
    throw new HttpsError(
      "permission-denied",
      "Tu ne peux pas agir pour ce membre",
    );
  }
  const data = snap.data()!;
  if (data.status !== GUARDIAN_STATUS_ACTIVE) {
    throw new HttpsError("permission-denied", "Lien parent inactif");
  }
  const permissions = guardianPermissions(data);
  if (!permissions[params.permission]) {
    throw new HttpsError("permission-denied", "Droit insuffisant");
  }
  return { forChild: true };
}

export function isCapStatus(status: string): boolean {
  return status === GUARDIAN_STATUS_ACTIVE || status === GUARDIAN_STATUS_PENDING;
}

/**
 * Nombre de liens parent occupant le plafond (guardians actifs / en attente,
 * sinon invitations parent `pending`). Lu dans [options.tx] si fourni, pour
 * que le contrôle du plafond et l'écriture soient atomiques.
 */
export async function countGuardiansOccupyingSlot(
  clubId: string,
  memberId: string,
  options?: { excludeInvitationId?: string; tx?: admin.firestore.Transaction },
): Promise<number> {
  const tx = options?.tx;
  const guardiansQuery = memberRef(clubId, memberId).collection("guardians");
  const guardiansSnap = tx ? await tx.get(guardiansQuery) : await guardiansQuery.get();
  let count = 0;
  for (const docSnap of guardiansSnap.docs) {
    const status = String(docSnap.data().status ?? "");
    if (isCapStatus(status)) count += 1;
  }
  if (count > 0) return count;

  const invitesQuery = invitationsCol(clubId)
    .where("memberId", "==", memberId)
    .where("status", "==", "pending");
  const invitesSnap = tx ? await tx.get(invitesQuery) : await invitesQuery.get();
  return invitesSnap.docs.filter((inviteDoc) => {
    if (inviteDoc.data().type !== INVITATION_TYPE_GUARDIAN) return false;
    if (
      options?.excludeInvitationId &&
      inviteDoc.id === options.excludeInvitationId
    ) {
      return false;
    }
    return true;
  }).length;
}

export async function writeGuardianAndParentLinks(params: {
  clubId: string;
  memberId: string;
  parentUid: string;
  relation: string;
  status: string;
  invitedBy: string;
}): Promise<void> {
  const now = admin.firestore.FieldValue.serverTimestamp();
  const gRef = guardianRef(params.clubId, params.memberId, params.parentUid);
  const uRef = userRef(params.parentUid);
  const isRevoked = params.status === GUARDIAN_STATUS_REVOKED;

  await db().runTransaction(async (tx) => {
    const userSnap = await tx.get(uRef);
    const existingLinks = userSnap.exists
      ? parseParentLinks(userSnap.data()?.parentLinks)
      : [];
    const nextLinks = isRevoked
      ? removeParentLink(existingLinks, params.clubId, params.memberId)
      : upsertParentLink(existingLinks, {
          clubId: params.clubId,
          memberId: params.memberId,
          relation: params.relation,
          status: params.status,
        });
    const guardianSnap = await tx.get(gRef);
    const guardianPayload: Record<string, unknown> = {
      parentUid: params.parentUid,
      clubId: params.clubId,
      memberId: params.memberId,
      relation: params.relation,
      status: params.status,
      permissions: { canView: true, canRsvp: true, canPay: true },
      invitedBy: params.invitedBy,
      updatedAt: now,
    };
    if (!guardianSnap.exists) {
      guardianPayload.createdAt = now;
    }
    if (isRevoked) {
      guardianPayload.revokedAt = now;
    }

    tx.set(gRef, guardianPayload, { merge: true });

    if (!userSnap.exists) {
      if (isRevoked) {
        // Révocation sans profil user : le doc guardian suffit.
        return;
      }
      throw new HttpsError(
        "failed-precondition",
        "Le compte parent n’a pas encore de profil",
      );
    }
    tx.update(uRef, {
      parentLinks: nextLinks,
      parentClubIds: parentClubIdsFromLinks(nextLinks),
      updatedAt: now,
    });
  });
}

export async function findPendingGuardianInviteForMember(
  clubId: string,
  memberId: string,
): Promise<admin.firestore.QueryDocumentSnapshot | null> {
  const invitesSnap = await invitationsCol(clubId)
    .where("memberId", "==", memberId)
    .where("status", "==", "pending")
    .get();
  const pendingInvite = invitesSnap.docs.find(
    (inviteDoc) => inviteDoc.data().type === INVITATION_TYPE_GUARDIAN,
  );
  return pendingInvite ?? null;
}

/** Charge une invitation guardian pending (par id ou membre). */
export async function loadPendingGuardianInvite(params: {
  clubId: string;
  memberId: string;
  invitationId?: string;
}): Promise<{
  ref: admin.firestore.DocumentReference;
  data: DocumentData;
  invitationId: string;
}> {
  if (params.invitationId) {
    const inviteRef = invitationsCol(params.clubId).doc(params.invitationId);
    const snap = await inviteRef.get();
    if (!snap.exists) {
      throw new HttpsError("not-found", "Invitation introuvable");
    }
    const data = snap.data()!;
    if (data.type !== INVITATION_TYPE_GUARDIAN) {
      throw new HttpsError("failed-precondition", "Invitation parent invalide");
    }
    if (data.status !== "pending") {
      throw new HttpsError("failed-precondition", "Invitation déjà traitée");
    }
    if (String(data.memberId ?? "") !== params.memberId) {
      throw new HttpsError("failed-precondition", "Invitation hors fiche");
    }
    return { ref: inviteRef, data, invitationId: snap.id };
  }

  const pending = await findPendingGuardianInviteForMember(
    params.clubId,
    params.memberId,
  );
  if (!pending) {
    throw new HttpsError("not-found", "Aucune invitation parent en attente");
  }
  return {
    ref: pending.ref,
    data: pending.data(),
    invitationId: pending.id,
  };
}

/**
 * Envoie le mail d’invitation parent (soft-fail) et trace lastEmail* sur l’invite.
 */
export async function sendGuardianInviteEmail(params: {
  clubId: string;
  club: DocumentData;
  member: DocumentData;
  email: string;
  code: string;
  inviteRef: DocumentReference;
  callerUid: string;
}): Promise<void> {
  const clubName =
    String(params.club.name ?? "").trim() || "ton club";
  const childFirstName = String(params.member.firstName ?? "").trim();
  const joinUrl = buildJoinUrl(params.code);
  const emailContent = buildGuyEmail({
    kind: "guardianInvite",
    clubId: params.clubId,
    clubName,
    clubLogoUrl: clubLogoUrlFromData(params.club as Record<string, unknown>),
    childFirstName,
    code: params.code,
    joinUrl,
    appStoreUrl: configuredAppStoreUrl(),
    playStoreUrl: configuredPlayStoreUrl(),
  });

  const brevoResult = await trySendGuyTransactionalEmail({
    toEmail: params.email,
    email: emailContent,
    context: `guardian-invite ${params.clubId}`,
  });

  const patch: Record<string, unknown> = {
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  };
  if (brevoResult) {
    patch.lastEmailSentAt = admin.firestore.FieldValue.serverTimestamp();
    patch.lastEmailSentBy = params.callerUid;
    patch.lastEmailTo = params.email;
    patch.lastEmailMessageId = brevoResult.messageId || null;
    patch.lastEmailError = admin.firestore.FieldValue.delete();
  } else {
    patch.lastEmailError = "brevo_send_failed";
  }
  await params.inviteRef.update(patch);
}
