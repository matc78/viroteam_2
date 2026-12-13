import {
  normalizePermissions,
  parsePermissions,
  type ClubPermission,
} from "@/lib/auth/permissions";
import {
  formatFirstName,
  formatLastName,
  formatLicense,
} from "@/lib/format/personDataFormat";
import { permissionsCopy } from "@/lib/copy/permissionsCopy";
import {
  CallableError,
  removeMember as removeMemberCallable,
  setMemberPermissions as setMemberPermissionsCallable,
} from "./callableService";
import { doc, getDoc, runTransaction, serverTimestamp, updateDoc } from "firebase/firestore";
import { getAppFirestore } from "./app";
import { invitationsCol, membersCol } from "./memberCollections";
import { linkedAccountUid } from "./memberRefs";
import { normalizeRequiredInviteEmail } from "./memberInvites";
import { Fields } from "./constants";

/**
 * Remplace les droits d’un membre via la callable `setMemberPermissions`
 * (droit Administrateur exigé, garde « dernier admin » et index
 * `club.adminIds` côté serveur). Retourne la liste normalisée.
 */
export async function updateMemberPermissions(params: {
  clubId: string;
  memberId: string;
  permissions: readonly ClubPermission[];
}): Promise<ClubPermission[]> {
  try {
    const result = await setMemberPermissionsCallable({
      clubId: params.clubId,
      memberId: params.memberId,
      permissions: normalizePermissions(params.permissions),
    });
    return parsePermissions(result.permissions);
  } catch (error) {
    if (isLastAdminError(error)) throw new Error(permissionsCopy.lastAdmin);
    throw error;
  }
}

/**
 * Vrai si la callable a refusé de retirer le dernier administrateur
 * (`failed-precondition` de `functions/src/memberAdmin.ts`, `details.reason`
 * `last-admin`).
 */
export function isLastAdminError(error: unknown): boolean {
  return error instanceof CallableError && error.reason === "last-admin";
}

/**
 * Retire un membre du club via la callable `removeMember`.
 * Le serveur refuse de retirer le dernier admin, supprime la fiche,
 * décrémente `memberCount`, retire des équipes, révoque
 * l’invitation pending et nettoie `users/{uid}.memberClubIds`.
 */
export async function removeMember(params: {
  clubId: string;
  memberId: string;
}): Promise<void> {
  await removeMemberCallable(params);
}

/** Met à jour `playerInfo.license` (crée playerInfo si absent). */
export async function updateMemberLicense(params: {
  clubId: string;
  memberId: string;
  license: string;
}): Promise<void> {
  const memberDocument = doc(membersCol(params.clubId), params.memberId);
  const snap = await getDoc(memberDocument);
  if (!snap.exists()) {
    throw new Error("Membre introuvable.");
  }

  const data = snap.data() as Record<string, unknown>;
  const existingInfo =
    data[Fields.playerInfo] && typeof data[Fields.playerInfo] === "object"
      ? { ...(data[Fields.playerInfo] as Record<string, unknown>) }
      : {};

  await updateDoc(memberDocument, {
    [Fields.playerInfo]: {
      ...existingInfo,
      [Fields.license]: formatLicense(params.license),
    },
    [Fields.updatedAt]: serverTimestamp(),
  });
}

/**
 * Met à jour prénom / nom d’un membre pas encore inscrit, sans toucher à l’e-mail.
 * Utile à l’import CSV quand la cellule e-mail est vide (on ne vide pas l’existant).
 */
export async function updatePendingMemberNames(params: {
  clubId: string;
  memberId: string;
  firstName: string;
  lastName: string;
}): Promise<void> {
  const trimmedFirst = formatFirstName(params.firstName);
  const trimmedLast = formatLastName(params.lastName);

  const db = getAppFirestore();
  const memberDocument = doc(membersCol(params.clubId), params.memberId);

  await runTransaction(db, async (tx) => {
    const memberSnap = await tx.get(memberDocument);
    if (!memberSnap.exists()) {
      throw new Error("Membre introuvable.");
    }
    const data = memberSnap.data() as Record<string, unknown>;
    if (linkedAccountUid(data)) {
      throw new Error(
        "Impossible de modifier l’identité d’un membre déjà inscrit.",
      );
    }

    const activeInvitationId = String(
      data[Fields.activeInvitationId] ?? "",
    ).trim();
    const inviteDocument = activeInvitationId
      ? doc(invitationsCol(params.clubId), activeInvitationId)
      : null;
    const inviteSnap = inviteDocument ? await tx.get(inviteDocument) : null;

    const existingSnapshot =
      data[Fields.snapshot] && typeof data[Fields.snapshot] === "object"
        ? { ...(data[Fields.snapshot] as Record<string, unknown>) }
        : {};
    const displayName = `${trimmedFirst} ${trimmedLast}`;
    const nextSnapshot: Record<string, unknown> = {
      ...existingSnapshot,
      [Fields.displayName]: displayName,
    };

    tx.update(memberDocument, {
      [Fields.firstName]: trimmedFirst,
      [Fields.lastName]: trimmedLast,
      [Fields.snapshot]: nextSnapshot,
      [Fields.updatedAt]: serverTimestamp(),
    });

    if (inviteDocument && inviteSnap?.exists()) {
      tx.update(inviteDocument, {
        [Fields.firstName]: trimmedFirst,
        [Fields.lastName]: trimmedLast,
        [Fields.updatedAt]: serverTimestamp(),
      });
    }
  });
}

/**
 * Met à jour prénom / nom / e-mail d’un membre pas encore inscrit.
 * L’e-mail est obligatoire ici (normalisé) car on prépare l’invitation :
 * seule cette adresse pourra accepter. Synchronisé sur l’invitation active
 * s’il en existe une.
 */
export async function updatePendingMemberProfile(params: {
  clubId: string;
  memberId: string;
  firstName: string;
  lastName: string;
  email: string;
}): Promise<void> {
  const trimmedFirst = formatFirstName(params.firstName);
  const trimmedLast = formatLastName(params.lastName);
  const trimmedEmail = normalizeRequiredInviteEmail(params.email);

  const db = getAppFirestore();
  const memberDocument = doc(membersCol(params.clubId), params.memberId);

  await runTransaction(db, async (tx) => {
    const memberSnap = await tx.get(memberDocument);
    if (!memberSnap.exists()) {
      throw new Error("Membre introuvable.");
    }
    const data = memberSnap.data() as Record<string, unknown>;
    if (linkedAccountUid(data)) {
      throw new Error(
        "Impossible de modifier l’identité d’un membre déjà inscrit.",
      );
    }

    const activeInvitationId = String(
      data[Fields.activeInvitationId] ?? "",
    ).trim();
    const inviteDocument = activeInvitationId
      ? doc(invitationsCol(params.clubId), activeInvitationId)
      : null;
    const inviteSnap = inviteDocument ? await tx.get(inviteDocument) : null;

    const existingSnapshot =
      data[Fields.snapshot] && typeof data[Fields.snapshot] === "object"
        ? { ...(data[Fields.snapshot] as Record<string, unknown>) }
        : {};
    const displayName = `${trimmedFirst} ${trimmedLast}`;
    const nextSnapshot: Record<string, unknown> = {
      ...existingSnapshot,
      [Fields.displayName]: displayName,
      [Fields.email]: trimmedEmail,
    };

    tx.update(memberDocument, {
      [Fields.firstName]: trimmedFirst,
      [Fields.lastName]: trimmedLast,
      [Fields.snapshot]: nextSnapshot,
      [Fields.updatedAt]: serverTimestamp(),
    });

    if (inviteDocument && inviteSnap?.exists()) {
      tx.update(inviteDocument, {
        [Fields.firstName]: trimmedFirst,
        [Fields.lastName]: trimmedLast,
        [Fields.email]: trimmedEmail,
        [Fields.updatedAt]: serverTimestamp(),
      });
    }
  });
}
