import { doc, getDoc, getDocs, limit, query, where } from "firebase/firestore";
import { getAppFirestore } from "./app";
import { invitationsCol, membersCol } from "./memberCollections";
import {
  MEMBERS_LIST_LIMIT,
  memberBadgeRank,
  type ClubMemberRecord,
} from "./memberTypes";
import { parseClubMember, sortKeyFirstName } from "./memberParsing";
import { Collections, Fields, InvitationStatus } from "./constants";
import { toDate } from "./types";

/** Charge une fiche membre par id. */
export async function getClubMember(
  clubId: string,
  memberId: string,
): Promise<ClubMemberRecord | null> {
  const snap = await getDoc(doc(membersCol(clubId), memberId));
  if (!snap.exists()) return null;
  return parseClubMember(snap.id, snap.data() as Record<string, unknown>);
}

/**
 * Charge des fiches membres par id (= uid quand la fiche est liée).
 * Un getDoc par id — adapté aux parents (pas de `list` sur `members`).
 * Les docs absents / refusés sont ignorés.
 */
export async function loadMembersByIds(
  clubId: string,
  memberIds: string[],
): Promise<ClubMemberRecord[]> {
  const uniqueIds = [...new Set(memberIds.map(String).filter(Boolean))];
  if (uniqueIds.length === 0) return [];

  const byMemberId = new Map<string, ClubMemberRecord>();

  await Promise.all(
    uniqueIds.map(async (memberId) => {
      try {
        const member = await getClubMember(clubId, memberId);
        if (member) byMemberId.set(member.memberId, member);
      } catch {
        // Doc non lisible pour ce compte : on ignore.
      }
    }),
  );

  return [...byMemberId.values()].sort((a, b) => {
    const badgeCmp = memberBadgeRank(a) - memberBadgeRank(b);
    if (badgeCmp !== 0) return badgeCmp;
    return sortKeyFirstName(a).localeCompare(sortKeyFirstName(b), "fr");
  });
}

/** Complète nom / avatar / e-mail depuis `users/{uid}` (repli si snapshot incomplet). */
async function enrichFromUserProfile(
  member: ClubMemberRecord,
): Promise<ClubMemberRecord> {
  if (!member.accountUid) return member;
  try {
    const userSnap = await getDoc(
      doc(getAppFirestore(), Collections.users, member.accountUid),
    );
    if (!userSnap.exists()) return member;
    const userData = userSnap.data() as Record<string, unknown>;
    return {
      ...member,
      displayName:
        member.displayName ||
        String(userData[Fields.displayName] ?? "").trim() ||
        member.displayName,
      avatarUrl:
        member.avatarUrl ??
        (typeof userData[Fields.avatarUrl] === "string"
          ? String(userData[Fields.avatarUrl])
          : null),
      email:
        member.email ??
        (typeof userData[Fields.email] === "string"
          ? String(userData[Fields.email])
          : null),
    };
  } catch {
    // Profil user illisible : on garde la fiche membre seule.
    return member;
  }
}

/**
 * Invitations en attente du club, indexées par id (une seule requête).
 * Joueur / tiers : liste refusée par les rules → map vide.
 */
async function loadPendingInvitationsById(
  clubId: string,
): Promise<Map<string, Record<string, unknown>>> {
  try {
    const snap = await getDocs(
      query(
        invitationsCol(clubId),
        where(Fields.status, "==", InvitationStatus.pending),
      ),
    );
    return new Map(
      snap.docs.map((docSnap) => [
        docSnap.id,
        docSnap.data() as Record<string, unknown>,
      ]),
    );
  } catch {
    return new Map();
  }
}

/**
 * Enrichit les fiches membres sans lecture par membre : compte lié déduit
 * d’`accountUid` (retiré à la suppression de compte), nom / avatar / e-mail
 * depuis le snapshot, invitations jointes en mémoire. `users/{uid}` n’est lu
 * qu’en repli pour les fiches liées dont le snapshot n’a pas d’e-mail.
 */
async function enrichMembers(
  clubId: string,
  members: ClubMemberRecord[],
): Promise<ClubMemberRecord[]> {
  const needsInvitations = members.some((member) => member.activeInvitationId);
  const invitationsById = needsInvitations
    ? await loadPendingInvitationsById(clubId)
    : new Map<string, Record<string, unknown>>();

  return Promise.all(
    members.map(async (member) => {
      let enriched: ClubMemberRecord = {
        ...member,
        hasLinkedAccount: Boolean(member.accountUid),
      };
      const invite = member.activeInvitationId
        ? invitationsById.get(member.activeInvitationId)
        : undefined;
      if (invite) {
        enriched = {
          ...enriched,
          pendingInviteCode: String(invite[Fields.code] ?? "") || null,
          pendingInviteExpiresAt: toDate(invite[Fields.expiresAt]),
        };
      }
      // Snapshot écrit à l’acceptation : sans e-mail, il est incomplet.
      return enriched.accountUid && !enriched.email
        ? enrichFromUserProfile(enriched)
        : enriched;
    }),
  );
}

/**
 * Fiches du club telles quelles, en une requête (sans enrichissement
 * invitation / profil) : pour les écrans qui n'affichent que noms et avatars.
 */
export async function listClubMemberRecords(
  clubId: string,
): Promise<ClubMemberRecord[]> {
  const snap = await getDocs(query(membersCol(clubId), limit(MEMBERS_LIST_LIMIT)));
  return snap.docs.map((docSnap) =>
    parseClubMember(docSnap.id, docSnap.data() as Record<string, unknown>),
  );
}

/**
 * Liste les membres du club (enrichis invitation + compte lié).
 * Tri : badge principal (Admin > Entraîneur > Joueur > Membre) puis prénom A→Z.
 */
export async function listClubMembers(
  clubId: string,
): Promise<ClubMemberRecord[]> {
  const snap = await getDocs(query(membersCol(clubId), limit(MEMBERS_LIST_LIMIT)));
  const members = await enrichMembers(
    clubId,
    snap.docs.map((docSnap) =>
      parseClubMember(docSnap.id, docSnap.data() as Record<string, unknown>),
    ),
  );

  members.sort((a, b) => {
    const badgeCmp = memberBadgeRank(a) - memberBadgeRank(b);
    if (badgeCmp !== 0) return badgeCmp;
    return sortKeyFirstName(a).localeCompare(sortKeyFirstName(b), "fr");
  });

  return members;
}
