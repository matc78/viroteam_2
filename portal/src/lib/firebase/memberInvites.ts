import {
  Timestamp,
  doc,
  runTransaction,
  serverTimestamp,
} from "firebase/firestore";
import { validateEmail } from "@/lib/auth/validateEmail";
import {
  formatFirstName,
  formatLastName,
} from "@/lib/format/personDataFormat";
import { joinCopy } from "@/lib/copy/joinCopy";
import { getAppFirestore } from "./app";
import { site, webJoinRedirectPath } from "@/lib/site";
import { appStoreLink, playStoreLink } from "@/lib/storeLinks";
import type { ClubRecord } from "./clubService";
import {
  invitationsCol,
  membersCol,
  clubRef,
} from "./memberCollections";
import {
  INVITE_CODE_CHARS,
  INVITE_CODE_LENGTH,
  INVITE_TTL_DAYS,
  type AddMemberResult,
  type ClubInvitationRecord,
  type ClubMemberRecord,
} from "./memberTypes";
import { linkedAccountUid } from "./memberRefs";
import {
  appendClubActivityToTransaction,
  ClubActivityTypes,
} from "./activityService";
import {
  Collections,
  Fields,
  InvitationStatus,
  InvitationTypes,
} from "./constants";

/**
 * Normalise un e-mail d’invitation (trim + lowercase) et vérifie qu’il est
 * présent et valide. L’e-mail est obligatoire : une invitation ne peut être
 * acceptée que par l’adresse invitée.
 */
export function normalizeRequiredInviteEmail(raw: string | undefined): string {
  const normalized = (raw ?? "").trim().toLowerCase();
  if (!normalized) {
    throw new Error(
      "L’e-mail est obligatoire : l’invitation ne peut être acceptée que par l’adresse invitée.",
    );
  }
  const formatError = validateEmail(normalized);
  if (formatError) {
    throw new Error(`E-mail invalide (« ${normalized} »). ${formatError}`);
  }
  return normalized;
}

/** Génère un code d’invitation alphanumérique (6 car., uppercase). */
export function generateInviteCode(length = INVITE_CODE_LENGTH): string {
  const bytes = new Uint8Array(length);
  crypto.getRandomValues(bytes);
  let code = "";
  for (let index = 0; index < length; index += 1) {
    code += INVITE_CODE_CHARS[bytes[index]! % INVITE_CODE_CHARS.length];
  }
  return code;
}

/** URL web absolue pour rejoindre avec un code (mailto / SMS). */
export function inviteJoinUrl(code: string): string {
  const base = site.url.replace(/\/$/, "");
  return `${base}${webJoinRedirectPath(code)}`;
}

/** Message FR prêt à copier pour WhatsApp / SMS / e-mail (voix Guy, aligné app). */
export function buildInviteMessage(params: {
  clubName: string;
  code: string;
}): string {
  return joinCopy.clubInviteMessage({
    clubName: params.clubName,
    code: params.code,
    joinUrl: inviteJoinUrl(params.code),
    appStoreUrl: appStoreLink("invite_share"),
    playStoreUrl: playStoreLink("invite_share"),
    siteUrl: site.url,
  });
}

/**
 * Ajoute un membre pré-créé + invitation pending (miroir Flutter).
 * Fiche sans droit ni équipe : droits et équipes se posent ensuite (Functions).
 * L’e-mail est obligatoire : il est normalisé (trim + lowercase) et écrit sur
 * `invitations/{id}.email` ET `members.snapshot.email`.
 */
export async function addMemberWithInvitation(params: {
  clubId: string;
  firstName: string;
  lastName: string;
  sentByUid: string;
  club: Pick<ClubRecord, "name" | "sport">;
  /** E-mail de l’invité (obligatoire, seul ce compte pourra accepter). */
  email: string;
  /** false pour import CSV (log agrégé côté appelant). */
  logActivity?: boolean;
}): Promise<AddMemberResult> {
  const trimmedFirst = formatFirstName(params.firstName);
  const trimmedLast = formatLastName(params.lastName);
  const trimmedEmail = normalizeRequiredInviteEmail(params.email);

  const db = getAppFirestore();
  const memberRef = doc(membersCol(params.clubId));
  const inviteRef = doc(invitationsCol(params.clubId));
  const clubDocument = clubRef(params.clubId);
  const code = generateInviteCode();
  const expiresAt = new Date();
  expiresAt.setDate(expiresAt.getDate() + INVITE_TTL_DAYS);
  const displayName = `${trimmedFirst} ${trimmedLast}`;

  await runTransaction(db, async (tx) => {
    const clubSnap = await tx.get(clubDocument);
    const memberCount =
      Number(clubSnap.data()?.[Fields.memberCount] ?? 0) || 0;

    const snapshot: Record<string, unknown> = {
      [Fields.displayName]: displayName,
      [Fields.email]: trimmedEmail,
    };

    const memberPayload: Record<string, unknown> = {
      [Fields.status]: "active",
      [Fields.playerInfo]: { [Fields.license]: "" },
      [Fields.firstName]: trimmedFirst,
      [Fields.lastName]: trimmedLast,
      [Fields.snapshot]: snapshot,
      [Fields.activeInvitationId]: inviteRef.id,
      [Fields.joinedAt]: serverTimestamp(),
      [Fields.updatedAt]: serverTimestamp(),
    };

    tx.set(memberRef, memberPayload);

    tx.set(inviteRef, {
      [Fields.code]: code,
      [Fields.type]: InvitationTypes.member,
      [Fields.status]: InvitationStatus.pending,
      [Fields.email]: trimmedEmail,
      [Fields.memberId]: memberRef.id,
      [Fields.sentBy]: params.sentByUid,
      [Fields.sentAt]: serverTimestamp(),
      [Fields.expiresAt]: Timestamp.fromDate(expiresAt),
      [Fields.clubName]: params.club.name,
      [Fields.clubSport]: params.club.sport,
      [Fields.firstName]: trimmedFirst,
      [Fields.lastName]: trimmedLast,
    });

    tx.update(clubDocument, {
      [Fields.memberCount]: memberCount + 1,
      [Fields.updatedAt]: serverTimestamp(),
    });

    if (params.logActivity !== false) {
      appendClubActivityToTransaction(tx, params.clubId, {
        type: ClubActivityTypes.membersAdded,
        actorUid: params.sentByUid,
        count: 1,
        summary: displayName,
        entityIds: [memberRef.id],
      });
    }
  });

  const member: ClubMemberRecord = {
    memberId: memberRef.id,
    permissions: [],
    coachTeamIds: [],
    status: "active",
    firstName: trimmedFirst,
    lastName: trimmedLast,
    displayName,
    accountUid: null,
    email: trimmedEmail,
    avatarUrl: null,
    teamIds: [],
    license: "",
    activeInvitationId: inviteRef.id,
    pendingInviteCode: code,
    pendingInviteExpiresAt: expiresAt,
    hasLinkedAccount: false,
    joinedAt: new Date(),
  };

  const invitation: ClubInvitationRecord = {
    id: inviteRef.id,
    clubId: params.clubId,
    code,
    status: InvitationStatus.pending,
    memberId: memberRef.id,
    sentBy: params.sentByUid,
    expiresAt,
    clubName: params.club.name,
    clubSport: params.club.sport,
    firstName: trimmedFirst,
    lastName: trimmedLast,
  };

  return { member, invitation };
}

/**
 * Crée une fiche membre sans invitation (import roster / invite plus tard).
 * E-mail optionnel : stocké dans `snapshot` pour `sendMemberInvites` depuis Activation.
 */
export async function addMemberWithoutInvitation(params: {
  clubId: string;
  firstName: string;
  lastName: string;
  sentByUid: string;
  /** E-mail à conserver sans créer d’invitation (normalisé si fourni). */
  email?: string;
  /** false pour import CSV (log agrégé côté appelant). */
  logActivity?: boolean;
}): Promise<ClubMemberRecord> {
  const trimmedFirst = formatFirstName(params.firstName);
  const trimmedLast = formatLastName(params.lastName);
  const trimmedEmail = params.email?.trim()
    ? normalizeRequiredInviteEmail(params.email)
    : null;

  const db = getAppFirestore();
  const memberRef = doc(membersCol(params.clubId));
  const clubDocument = clubRef(params.clubId);
  const displayName = `${trimmedFirst} ${trimmedLast}`;

  await runTransaction(db, async (tx) => {
    const clubSnap = await tx.get(clubDocument);
    const memberCount =
      Number(clubSnap.data()?.[Fields.memberCount] ?? 0) || 0;

    const snapshot: Record<string, unknown> = {
      [Fields.displayName]: displayName,
    };
    if (trimmedEmail) {
      snapshot[Fields.email] = trimmedEmail;
    }

    const memberPayload: Record<string, unknown> = {
      [Fields.status]: "active",
      [Fields.playerInfo]: { [Fields.license]: "" },
      [Fields.firstName]: trimmedFirst,
      [Fields.lastName]: trimmedLast,
      [Fields.snapshot]: snapshot,
      [Fields.joinedAt]: serverTimestamp(),
      [Fields.updatedAt]: serverTimestamp(),
    };

    tx.set(memberRef, memberPayload);

    tx.update(clubDocument, {
      [Fields.memberCount]: memberCount + 1,
      [Fields.updatedAt]: serverTimestamp(),
    });

    if (params.logActivity !== false) {
      appendClubActivityToTransaction(tx, params.clubId, {
        type: ClubActivityTypes.membersAdded,
        actorUid: params.sentByUid,
        count: 1,
        summary: displayName,
        entityIds: [memberRef.id],
      });
    }
  });

  return {
    memberId: memberRef.id,
    permissions: [],
    coachTeamIds: [],
    status: "active",
    firstName: trimmedFirst,
    lastName: trimmedLast,
    displayName,
    accountUid: null,
    email: trimmedEmail,
    avatarUrl: null,
    teamIds: [],
    license: "",
    activeInvitationId: null,
    pendingInviteCode: null,
    pendingInviteExpiresAt: null,
    hasLinkedAccount: false,
    joinedAt: new Date(),
  };
}

/**
 * Prolonge une invitation pending : remet expiresAt à aujourd’hui + INVITE_TTL_DAYS.
 * Refusé si le membre a déjà un compte lié.
 */
export async function extendMemberInvitation(params: {
  clubId: string;
  memberId: string;
}): Promise<{ code: string; expiresAt: Date }> {
  const { clubId, memberId } = params;
  const db = getAppFirestore();
  const memberDocument = doc(membersCol(clubId), memberId);
  const expiresAt = new Date();
  expiresAt.setDate(expiresAt.getDate() + INVITE_TTL_DAYS);

  return runTransaction(db, async (tx) => {
    const memberSnap = await tx.get(memberDocument);
    if (!memberSnap.exists()) {
      throw new Error("Membre introuvable.");
    }

    const memberData = memberSnap.data() as Record<string, unknown>;
    if (linkedAccountUid(memberData)) {
      throw new Error("Ce membre a déjà un compte lié.");
    }

    const inviteId =
      typeof memberData[Fields.activeInvitationId] === "string"
        ? String(memberData[Fields.activeInvitationId])
        : "";
    if (!inviteId) {
      throw new Error("Aucune invitation active à prolonger.");
    }

    const inviteDocument = doc(invitationsCol(clubId), inviteId);
    const inviteSnap = await tx.get(inviteDocument);
    if (!inviteSnap.exists()) {
      throw new Error("Invitation introuvable.");
    }

    const inviteData = inviteSnap.data() as Record<string, unknown>;
    if (String(inviteData[Fields.status] ?? "") !== InvitationStatus.pending) {
      throw new Error("L’invitation n’est plus en attente.");
    }

    const code = String(inviteData[Fields.code] ?? "").trim();
    if (!code) {
      throw new Error("Code d’invitation manquant.");
    }

    tx.update(inviteDocument, {
      [Fields.expiresAt]: Timestamp.fromDate(expiresAt),
      [Fields.updatedAt]: serverTimestamp(),
    });
    tx.update(memberDocument, {
      [Fields.updatedAt]: serverTimestamp(),
    });

    return { code, expiresAt };
  });
}

/**
 * Régénère (ou crée) une invitation : expire l’ancienne pending si présente,
 * crée un nouveau code valable INVITE_TTL_DAYS. Refusé si compte déjà lié.
 */
export async function regenerateMemberInvitation(params: {
  clubId: string;
  memberId: string;
  sentByUid: string;
  club: Pick<ClubRecord, "name" | "sport">;
}): Promise<{ code: string; expiresAt: Date }> {
  const { clubId, memberId, sentByUid, club } = params;
  const db = getAppFirestore();
  const memberDocument = doc(membersCol(clubId), memberId);
  const newInviteRef = doc(invitationsCol(clubId));
  const code = generateInviteCode();
  const expiresAt = new Date();
  expiresAt.setDate(expiresAt.getDate() + INVITE_TTL_DAYS);

  await runTransaction(db, async (tx) => {
    const memberSnap = await tx.get(memberDocument);
    if (!memberSnap.exists()) {
      throw new Error("Membre introuvable.");
    }

    const memberData = memberSnap.data() as Record<string, unknown>;
    if (linkedAccountUid(memberData)) {
      throw new Error("Ce membre a déjà un compte lié.");
    }

    const firstName = String(memberData[Fields.firstName] ?? "").trim();
    const lastName = String(memberData[Fields.lastName] ?? "").trim();
    const snapshot =
      (memberData[Fields.snapshot] as Record<string, unknown> | undefined) ?? {};
    const displayName =
      String(snapshot[Fields.displayName] ?? "").trim() ||
      [firstName, lastName].filter(Boolean).join(" ");
    const snapshotEmail = String(snapshot[Fields.email] ?? "")
      .trim()
      .toLowerCase();
    if (!snapshotEmail) {
      throw new Error(
        "Ajoutez un e-mail à ce membre avant de régénérer son invitation : seule l’adresse invitée pourra l’accepter.",
      );
    }

    const previousInviteId =
      typeof memberData[Fields.activeInvitationId] === "string"
        ? String(memberData[Fields.activeInvitationId])
        : null;

    const previousInviteDocument = previousInviteId
      ? doc(invitationsCol(clubId), previousInviteId)
      : null;
    const previousInviteSnap = previousInviteDocument
      ? await tx.get(previousInviteDocument)
      : null;

    if (
      previousInviteDocument &&
      previousInviteSnap?.exists() &&
      String(previousInviteSnap.data()?.[Fields.status] ?? "") ===
        InvitationStatus.pending
    ) {
      tx.update(previousInviteDocument, {
        [Fields.status]: InvitationStatus.expired,
        [Fields.updatedAt]: serverTimestamp(),
      });
    }

    tx.set(newInviteRef, {
      [Fields.code]: code,
      [Fields.type]: InvitationTypes.member,
      [Fields.status]: InvitationStatus.pending,
      [Fields.email]: snapshotEmail,
      [Fields.memberId]: memberId,
      [Fields.sentBy]: sentByUid,
      [Fields.sentAt]: serverTimestamp(),
      [Fields.expiresAt]: Timestamp.fromDate(expiresAt),
      [Fields.clubName]: club.name,
      [Fields.clubSport]: club.sport,
      [Fields.firstName]: firstName || displayName,
      [Fields.lastName]: lastName,
    });

    tx.update(memberDocument, {
      [Fields.activeInvitationId]: newInviteRef.id,
      [Fields.updatedAt]: serverTimestamp(),
    });
  });

  return { code, expiresAt };
}
