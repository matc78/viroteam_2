import { getOwnMemberId } from "@/lib/firebase/memberRefs";
import { ClubRecord } from "./clubService";
import {
  HOME_PREVIEW_EVENT_LIMIT,
  loadTeamsForClub,
  loadUpcomingEvents,
} from "./eventService";
import { MemberFeeStatuses } from "./constants";
import {
  getActiveSeason,
  listMemberFees,
  remainingCents,
} from "./feeService";
import {
  announcementTargetLabel,
  loadClubAnnouncements,
  partitionAnnouncements,
} from "./announcementService";
import {
  teamsCoachedByViewer,
  teamsPlayedByViewer,
} from "@/lib/teams/viewerTeamScope";
import { loadRecentPresenceRate } from "@/lib/firebase/attendanceService";
import {
  buildAttention,
  buildCollections,
  buildFeeSegments,
  countPendingAids,
} from "./homeComputations";
import { splitPersonalUpcomingEvents } from "./homeEventScope";
import type { HomeAnnouncementPreview, HomeDashboardData, HomeKpi } from "./homeTypes";

const HOME_ANNOUNCEMENT_PREVIEW_LIMIT = 5;

/**
 * Agrège les données home admin depuis Firestore (KPIs, charts, events).
 */
/** Annonces lues pour l’aperçu accueil (les actives sont parmi les récentes). */
const HOME_ANNOUNCEMENT_SCAN_LIMIT = 50;

export async function loadHomeDashboard(params: {
  club: ClubRecord;
  adminDisplayName: string;
  uid?: string;
  /** Droit `viewFees` : sans lui, aucune lecture ni indicateur cotisations. */
  includeFees: boolean;
  /** Voit tout le club (page Présences) : tuile « Taux de oui » du club. */
  includePresence: boolean;
}): Promise<HomeDashboardData> {
  const teamsPromise = loadTeamsForClub(params.club.id);
  // Indicateur secondaire, lancé en parallèle : une erreur ne bloque pas.
  const presencePromise = params.includePresence
    ? loadRecentPresenceRate({ clubId: params.club.id, teams: teamsPromise })
        .catch(() => null)
    : Promise.resolve(null);
  // Tout en parallèle ; les cotisations suivent la saison sans attendre le reste.
  const [linkedMemberId, { season, fees }, teams, allUpcomingEvents, clubAnnouncements] =
    await Promise.all([
      params.uid
        ? getOwnMemberId(params.club.id, params.uid)
        : Promise.resolve(null),
      getActiveSeason(params.club.id).then(async (activeSeason) => ({
        season: activeSeason,
        fees:
          activeSeason && params.includeFees
            ? await listMemberFees(params.club.id, activeSeason.id)
            : [],
      })),
      teamsPromise,
      loadUpcomingEvents(params.club.id, { repairAudience: true }),
      // Accueil : seules les plus récentes peuvent encore être actives.
      loadClubAnnouncements(params.club.id, {
        limit: HOME_ANNOUNCEMENT_SCAN_LIMIT,
      }),
    ]);
  const presenceRate30d = await presencePromise;
  const teamNamesById = new Map(
    teams.map((team) => [team.id, team.name] as const),
  );
  const { active: activeAnnouncements } =
    partitionAnnouncements(clubAnnouncements);
  const announcements: HomeAnnouncementPreview[] = activeAnnouncements
    .slice(0, HOME_ANNOUNCEMENT_PREVIEW_LIMIT)
    .map((announcement) => ({
      id: announcement.id,
      message: announcement.message,
      senderName: [announcement.senderFirstName, announcement.senderLastName]
        .filter(Boolean)
        .join(" ")
        .trim() || "Club",
      createdAt: announcement.createdAt,
      targetLabel: announcementTargetLabel(announcement, teamNamesById),
    }));
  const upcomingEvents = allUpcomingEvents.slice(0, HOME_PREVIEW_EVENT_LIMIT);
  const upcomingEventCount = allUpcomingEvents.length;
  const pendingAids = countPendingAids(fees);
  const segments = buildFeeSegments(fees);

  const viewerMemberId = params.uid ?? null;
  const coachedTeams = teamsCoachedByViewer(teams, viewerMemberId);
  const playedTeams = teamsPlayedByViewer(teams, viewerMemberId);
  const { coachedUpcomingEvents, playerUpcomingEvents } =
    splitPersonalUpcomingEvents({
      events: allUpcomingEvents,
      coachedTeamIds: new Set(coachedTeams.map((team) => team.id)),
      playedTeamIds: new Set(playedTeams.map((team) => team.id)),
      memberId: viewerMemberId,
    });

  const billableFees = fees.filter(
    (fee) => fee.status !== MemberFeeStatuses.exonere,
  );
  const paidCount = billableFees.filter(
    (fee) => fee.status === MemberFeeStatuses.paye,
  ).length;
  const paidPercent =
    billableFees.length > 0
      ? Math.round((paidCount / billableFees.length) * 100)
      : 0;

  const remainingDueEuros = season
    ? Math.round(
        fees.reduce((sum, fee) => sum + remainingCents(fee, season), 0) / 100,
      )
    : 0;

  const eventsWithInvitees = allUpcomingEvents.filter(
    (event) => event.rsvpTotal > 0,
  );
  const averageRsvpPercent =
    eventsWithInvitees.length > 0
      ? Math.round(
          (eventsWithInvitees.reduce(
            (sum, event) => sum + event.rsvpYes / event.rsvpTotal,
            0,
          ) /
            eventsWithInvitees.length) *
            100,
        )
      : 0;

  return {
    clubName: params.club.name,
    seasonLabel: season ? `Saison ${season.seasonLabel}` : "Aucune saison active",
    adminDisplayName: params.adminDisplayName,
    linkedMemberId,
    hasCoachedTeams: coachedTeams.length > 0,
    hasPlayerTeams: playedTeams.length > 0,
    kpis: ([
      {
        id: "events",
        label: "Événements à venir",
        value: upcomingEventCount,
        hint: "Prochains 14 jours",
        tone: "neutral",
      },
      {
        id: "rsvp-rate",
        label: "Taux RSVP moyen",
        value: averageRsvpPercent,
        suffix: "%",
        hint: "Oui / convoqués · 14 j",
        tone: "accent",
      },
      ...(presenceRate30d === null
        ? []
        : [
            {
              id: "presence-30d",
              label: "Taux de oui",
              value: presenceRate30d,
              suffix: "%",
              hint: "Oui / convoqués · 30 derniers jours",
              tone: "neutral",
            } satisfies HomeKpi,
          ]),
      {
        id: "paid-rate",
        label: "Cotisations soldées",
        value: paidPercent,
        suffix: "%",
        hint: season ? "Hors exonérés" : "Crée une saison",
        tone: "success",
      },
      {
        id: "due-euros",
        label: "Reste dû",
        value: remainingDueEuros,
        suffix: "€",
        hint: season ? "À encaisser" : "Crée une saison",
        tone: "warning",
      },
    ] satisfies HomeKpi[]).filter(
      (kpi) =>
        params.includeFees || (kpi.id !== "paid-rate" && kpi.id !== "due-euros"),
    ),
    announcements,
    feeStatus: segments,
    collections: buildCollections(fees),
    upcomingEvents,
    coachedUpcomingEvents,
    playerUpcomingEvents,
    attentionItems: buildAttention({
      fees,
      season,
      events: allUpcomingEvents,
      pendingAids,
      includeFees: params.includeFees,
    }),
  };
}
