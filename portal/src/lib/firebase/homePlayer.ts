import { getOwnMemberId } from "@/lib/firebase/memberRefs";
import { ClubRecord } from "./clubService";
import {
  HOME_PREVIEW_EVENT_LIMIT,
  loadTeamsForClub,
  loadUpcomingEvents,
} from "./eventService";
import {
  getActiveSeason,
  getMemberFee,
  remainingCents,
  type MemberFeeRecord,
} from "./feeService";
import {
  getClubMember,
  type ClubMemberRecord,
} from "./memberService";
import { loadAnnouncementsForMember } from "./announcementService";
import { eventVisibleToPlayer } from "@/lib/teams/viewerTeamScope";
import { resolveMemberTeams } from "@/lib/members/membersView";
import type { PlayerHomeDashboardData } from "./homeTypes";

/**
 * Home joueur : prochains events + RSVP, annonces actives visibles.
 */
export async function loadPlayerHomeDashboard(params: {
  club: ClubRecord;
  displayName: string;
  uid: string;
}): Promise<PlayerHomeDashboardData> {
  // Sa propre fiche suffit : pas de liste complète des membres.
  const [linkedMemberId, teams, allUpcomingEvents, season] = await Promise.all([
    getOwnMemberId(params.club.id, params.uid),
    loadTeamsForClub(params.club.id),
    loadUpcomingEvents(params.club.id),
    getActiveSeason(params.club.id),
  ]);
  const member = linkedMemberId
    ? await getClubMember(params.club.id, linkedMemberId).catch(() => null)
    : null;

  const playerTeams = teams.filter((team) =>
    team.playerIds.includes(params.uid),
  );
  const viewerTeamIdSet = new Set(playerTeams.map((team) => team.id));

  const scopedEvents = allUpcomingEvents
    .filter((event) =>
      eventVisibleToPlayer({
        event,
        viewerTeamIds: viewerTeamIdSet,
        memberId: params.uid,
      }),
    )
    .slice(0, HOME_PREVIEW_EVENT_LIMIT);

  const feeMemberId = linkedMemberId;
  const loadFee = async (): Promise<MemberFeeRecord | null> => {
    if (!season || !feeMemberId) return null;
    try {
      return await getMemberFee(params.club.id, season.id, feeMemberId);
    } catch {
      // Cotisation illisible : on laisse l’accueil sans encart frais.
      return null;
    }
  };
  const feePromise = loadFee();

  let announcements: PlayerHomeDashboardData["announcements"] = [];
  if (member) {
    const memberWithTeams: ClubMemberRecord = {
      ...member,
      teamIds:
        member.teamIds.length > 0
          ? member.teamIds
          : resolveMemberTeams(member, teams).teamIds,
    };
    const teamCategoryById = new Map(
      teams.map((team) => [team.id, team.category]),
    );
    const loaded = await loadAnnouncementsForMember({
      clubId: params.club.id,
      member: memberWithTeams,
      teamCategoryById,
    });
    announcements = loaded.map((announcement) => ({
      id: announcement.id,
      message: announcement.message,
      senderName: [announcement.senderFirstName, announcement.senderLastName]
        .filter(Boolean)
        .join(" ")
        .trim() || "Club",
      createdAt: announcement.createdAt,
    }));
  }

  const fee = await feePromise;
  const remainingFeeCents = fee && season ? remainingCents(fee, season) : 0;

  return {
    clubName: params.club.name,
    displayName: params.displayName,
    linkedMemberId,
    upcomingEvents: scopedEvents,
    announcements,
    fee,
    season,
    remainingCents: remainingFeeCents,
  };
}
