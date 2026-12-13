import { parsePermissions } from "@/lib/auth/permissions";
import { linkedAccountUid } from "./memberRefs";
import { type ClubMemberRecord } from "./memberTypes";
import { Fields } from "./constants";
import { toDate } from "./types";

export function sortKeyFirstName(member: ClubMemberRecord): string {
  const first = member.firstName.trim();
  if (first) return first.toLowerCase();
  const parts = member.displayName.trim().split(/\s+/);
  if (parts[0]) return parts[0].toLowerCase();
  return member.displayName.toLowerCase();
}

function parseLicense(data: Record<string, unknown>): string {
  const playerInfo = data[Fields.playerInfo];
  if (!playerInfo || typeof playerInfo !== "object") return "";
  const license = (playerInfo as Record<string, unknown>)[Fields.license];
  return typeof license === "string" ? license.trim() : "";
}

function parseTeamIds(raw: unknown): string[] {
  if (!Array.isArray(raw)) return [];
  return raw.map(String).filter(Boolean);
}

/** Parse un document members/{memberId} (sans enrichissement). */
export function parseClubMember(
  id: string,
  data: Record<string, unknown>,
): ClubMemberRecord {
  const snapshot =
    (data[Fields.snapshot] as Record<string, unknown> | undefined) ?? {};
  const firstName = String(data[Fields.firstName] ?? "").trim();
  const lastName = String(data[Fields.lastName] ?? "").trim();
  const snapshotName = String(snapshot[Fields.displayName] ?? "").trim();
  const displayName =
    snapshotName ||
    [firstName, lastName].filter(Boolean).join(" ") ||
    String(data[Fields.displayName] ?? "").trim();

  return {
    memberId: id,
    permissions: parsePermissions(data[Fields.permissions]),
    coachTeamIds: parseTeamIds(data[Fields.coachTeamIds]),
    status: String(data[Fields.status] ?? "active"),
    firstName,
    lastName,
    displayName: displayName || "Membre",
    accountUid: linkedAccountUid(data),
    email:
      typeof snapshot[Fields.email] === "string"
        ? String(snapshot[Fields.email]).trim() || null
        : null,
    avatarUrl:
      typeof snapshot[Fields.avatarUrl] === "string"
        ? String(snapshot[Fields.avatarUrl]).trim() || null
        : null,
    teamIds: parseTeamIds(data[Fields.teamIds]),
    license: parseLicense(data),
    activeInvitationId:
      typeof data[Fields.activeInvitationId] === "string"
        ? String(data[Fields.activeInvitationId])
        : null,
    pendingInviteCode: null,
    pendingInviteExpiresAt: null,
    hasLinkedAccount: false,
    joinedAt: toDate(data[Fields.joinedAt]),
  };
}
