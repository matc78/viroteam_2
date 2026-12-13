import {
  MEMBER_BADGES,
  primaryBadge,
  type ClubPermission,
  type MemberBadgeSource,
} from "@/lib/auth/permissions";

/** Membre club enrichi pour le portail (badges : `derivedBadges`). */
export type ClubMemberRecord = {
  memberId: string;
  /** Droits club de la fiche (seule autorité, écrits par les Functions). */
  permissions: ClubPermission[];
  /** Équipes entraînées (`coachTeamIds`, dérivé de `teams.coachIds`). */
  coachTeamIds: string[];
  status: string;
  firstName: string;
  lastName: string;
  displayName: string;
  accountUid: string | null;
  email: string | null;
  avatarUrl: string | null;
  teamIds: string[];
  license: string;
  activeInvitationId: string | null;
  pendingInviteCode: string | null;
  pendingInviteExpiresAt: Date | null;
  hasLinkedAccount: boolean;
  joinedAt: Date | null;
};

/** Invitation créée avec un membre. */
export type ClubInvitationRecord = {
  id: string;
  clubId: string;
  code: string;
  status: string;
  memberId: string;
  sentBy: string;
  expiresAt: Date;
  clubName: string;
  clubSport: string;
  firstName: string;
  lastName: string;
};

/** Résultat d’ajout membre + invitation. */
export type AddMemberResult = {
  member: ClubMemberRecord;
  invitation: ClubInvitationRecord;
};

export const INVITE_CODE_CHARS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
export const INVITE_CODE_LENGTH = 6;
export const INVITE_TTL_DAYS = 7;
export const MEMBERS_LIST_LIMIT = 500;

/** Rang de tri par badge principal : admin, coach, joueur, puis membre. */
export function memberBadgeRank(member: MemberBadgeSource): number {
  return MEMBER_BADGES.indexOf(primaryBadge(member));
}

/** True si le membre a un code d’invitation encore valide (pending + non expiré). */
export function isMemberInviteValid(member: {
  pendingInviteCode: string | null;
  pendingInviteExpiresAt: Date | string | null;
}): boolean {
  if (!member.pendingInviteCode) return false;
  if (!member.pendingInviteExpiresAt) return true;
  const expiresAt =
    member.pendingInviteExpiresAt instanceof Date
      ? member.pendingInviteExpiresAt
      : new Date(member.pendingInviteExpiresAt);
  if (Number.isNaN(expiresAt.getTime())) return false;
  return expiresAt.getTime() >= Date.now();
}
