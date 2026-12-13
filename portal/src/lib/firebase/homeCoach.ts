import { getOwnMemberId } from "@/lib/firebase/memberRefs";
import { ClubRecord } from "./clubService";
import {
  loadTeamsForClub,
  loadUpcomingEvents,
} from "./eventService";
import { listClubMembers } from "./memberService";
import {
  eventTouchesTeams,
  eventVisibleToPlayer,
  teamsCoachedByViewer,
  teamsPlayedByViewer,
} from "@/lib/teams/viewerTeamScope";
import { resolveMemberTeams } from "@/lib/members/membersView";
import { loadRecentPresenceRate } from "@/lib/firebase/attendanceService";
import { nextWeekWindow, splitPersonalUpcomingEvents } from "./homeEventScope";
import type {
  CoachHomeDashboardData,
  CoachWeekEventSummary,
} from "./homeTypes";

/**
 * Home coach : KPIs équipes entraînées + 2 listes events (coach / joueur).
 */
export async function loadCoachHomeDashboard(params: {
  club: ClubRecord;
  displayName: string;
  uid: string;
}): Promise<CoachHomeDashboardData> {
  const teamsPromise = loadTeamsForClub(params.club.id);
  // Taux de oui de ses équipes, lancé en parallèle (indicateur secondaire).
  const presencePromise = loadRecentPresenceRate({
    clubId: params.club.id,
    teams: teamsPromise.then((all) => teamsCoachedByViewer(all, params.uid)),
  }).catch(() => null);
  const [teams, members, allUpcomingEvents, linkedMemberId] = await Promise.all([
    teamsPromise,
    listClubMembers(params.club.id),
    loadUpcomingEvents(params.club.id, { repairAudience: true }),
    getOwnMemberId(params.club.id, params.uid),
  ]);

  const coachedTeams = teamsCoachedByViewer(teams, params.uid);
  const playedTeams = teamsPlayedByViewer(teams, params.uid);
  const coachedTeamIdSet = new Set(coachedTeams.map((team) => team.id));
  const playedTeamIdSet = new Set(playedTeams.map((team) => team.id));

  const memberIdSet = new Set<string>();
  for (const team of coachedTeams) {
    for (const playerId of team.playerIds) {
      if (playerId) memberIdSet.add(playerId);
    }
    for (const coachId of team.coachIds) {
      if (coachId) memberIdSet.add(coachId);
    }
  }
  for (const member of members) {
    const resolved = resolveMemberTeams(member, teams);
    if (resolved.teamIds.some((teamId) => coachedTeamIdSet.has(teamId))) {
      memberIdSet.add(member.memberId);
    }
  }

  const scopedMembers = members.filter((member) =>
    memberIdSet.has(member.memberId),
  );

  const { coachedUpcomingEvents, playerUpcomingEvents } =
    splitPersonalUpcomingEvents({
      events: allUpcomingEvents,
      coachedTeamIds: coachedTeamIdSet,
      playedTeamIds: playedTeamIdSet,
      memberId: params.uid,
    });

  const { start, end } = nextWeekWindow();
  const startMs = start.getTime();
  const endMs = end.getTime();
  const weekEvents: CoachWeekEventSummary[] = coachedUpcomingEvents
    .filter((event) => {
      const ms = new Date(event.startsAt).getTime();
      return ms >= startMs && ms < endMs;
    })
    .map((event) => ({
      id: event.id,
      title: event.title,
      startsAt: event.startsAt,
      type: event.type,
      teamLabels: event.teamLabels,
      rsvpYes: event.rsvpYes,
      rsvpNo: event.rsvpNo,
      rsvpPending: event.rsvpPending,
      rsvpTotal: event.rsvpTotal,
    }));

  // Compteur entraînements : équipes coachées + joueur (aperçu KPIs).
  const trainingCount = allUpcomingEvents.filter((event) => {
    if (event.type !== "training") return false;
    if (eventTouchesTeams(event, coachedTeamIdSet)) return true;
    return eventVisibleToPlayer({
      event,
      viewerTeamIds: playedTeamIdSet,
      memberId: params.uid,
    });
  }).length;

  return {
    clubName: params.club.name,
    displayName: params.displayName,
    linkedMemberId,
    memberCount: scopedMembers.length,
    teams: coachedTeams.map((team) => ({
      id: team.id,
      name: team.name,
      category: team.category,
      playerCount: team.playerIds.length,
    })),
    hasPlayerTeams: playedTeams.length > 0,
    trainingCount,
    presenceRate: await presencePromise,
    coachedUpcomingEvents,
    playerUpcomingEvents,
    weekEvents,
  };
}
