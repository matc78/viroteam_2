import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/club/providers/guardian_scope_providers.dart';
import 'package:viro_team_v2/features/club/utils/opponent_rank.dart';
import 'package:viro_team_v2/features/standings/providers/standings_providers.dart';
import 'package:viro_team_v2/features/teams/providers/team_providers.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/club_team.dart';
import 'package:viro_team_v2/models/team_federation.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/utils/date_format_fr.dart';
import 'package:viro_team_v2/utils/stream_switch_map.dart';

/// Nombre de jours couverts par le carrousel des matchs à domicile.
const clubHomeMatchesWindowDays = 7;

/// Match à domicile à venir d'une équipe du club, avec son contexte de
/// classement (rangs `null` sans classement ou adversaire introuvable).
class ClubHomeMatch {
  const ClubHomeMatch({
    required this.event,
    required this.team,
    this.clubRank,
    this.clubPreviousRank,
    this.opponentRank,
  });

  final ClubEvent event;
  final ClubTeam team;
  final int? clubRank;
  final int? clubPreviousRank;
  final int? opponentRank;
}

/// Jour de [date] à minuit.
DateTime _dayOf(DateTime date) => DateTime(date.year, date.month, date.day);

/// Matchs à domicile non annulés dont le début est dans [now, now + 7 j),
/// triés par début, avec rangs de classement de l'équipe et de l'adversaire.
///
/// Un match sans heure lisible compte au jour près : visible toute sa
/// journée, rangé après les matchs à l'heure du même jour (23 h 59, comme
/// côté serveur).
///
/// [teams] : équipes par id (un événement sans équipe connue est ignoré) ;
/// [standingsByTeam] : classement par id d'équipe, `null` si indisponible.
List<ClubHomeMatch> buildClubHomeMatches({
  required List<ClubEvent> events,
  required Map<String, ClubTeam> teams,
  required Map<String, PoolStandings?> standingsByTeam,
  required DateTime now,
}) {
  final windowEnd = now.add(const Duration(days: clubHomeMatchesWindowDays));
  final today = _dayOf(now);
  final candidates = <({ClubEvent event, ClubTeam team, DateTime start})>[];
  for (final event in events) {
    if (event.type != EventTypes.match ||
        event.matchVenue != MatchVenues.home ||
        event.canceled) {
      continue;
    }
    final day = _dayOf(event.date);
    final timed = combineEventDateTime(event.date, event.startTime);
    final visibleFrom = timed ?? day;
    if (visibleFrom.isBefore(timed == null ? today : now) ||
        !visibleFrom.isBefore(windowEnd)) {
      continue;
    }
    final start = timed ?? day.add(const Duration(hours: 23, minutes: 59));
    final team = _firstKnownTeam(event, teams);
    if (team == null) continue;
    candidates.add((event: event, team: team, start: start));
  }
  candidates.sort((a, b) => a.start.compareTo(b.start));

  return [
    for (final candidate in candidates)
      _withRanks(
        candidate.event,
        candidate.team,
        standingsByTeam[candidate.team.id],
      ),
  ];
}

ClubTeam? _firstKnownTeam(ClubEvent event, Map<String, ClubTeam> teams) {
  for (final teamId in event.teamIds) {
    final team = teams[teamId];
    if (team != null) return team;
  }
  return null;
}

ClubHomeMatch _withRanks(
  ClubEvent event,
  ClubTeam team,
  PoolStandings? standings,
) {
  final teamKey = team.federation?.teamKey;
  final clubRow = (standings == null || teamKey == null)
      ? null
      : standings.rowFor(teamKey);
  return ClubHomeMatch(
    event: event,
    team: team,
    clubRank: clubRow?.rank,
    clubPreviousRank: clubRow?.previousRank,
    opponentRank: standings == null
        ? null
        : opponentRow(standings, event.opponentName)?.rank,
  );
}

/// Événements du club sur la fenêtre du carrousel : requête club pour un
/// membre, requêtes par équipe d'enfant pour un parent sans fiche (seules
/// lisibles selon les rules).
final clubHomeEventsProvider = StreamProvider.autoDispose
    .family<List<ClubEvent>, String>((ref, clubId) {
      final auth = ref.watch(firestoreAuthReadyProvider).value;
      if (auth == null) return Stream.value(const <ClubEvent>[]);
      final eventService = ref.read(eventServiceProvider);
      final today = DateTime.now();
      final start = DateTime(today.year, today.month, today.day);
      // Un jour de marge : la borne de fin est exclusive, au jour près.
      final endExclusive = start.add(
        const Duration(days: clubHomeMatchesWindowDays + 1),
      );

      if (ref.watch(isGuardianOnlyInClubProvider(clubId))) {
        return Stream.fromFuture(
          ref.watch(guardianChildTeamIdsProvider(clubId).future),
        ).switchMap(
          (childTeamIds) => eventService.watchGuardianEventsInRange(
            clubId: clubId,
            childTeamIds: childTeamIds,
            start: start,
            endExclusive: endExclusive,
          ),
        );
      }
      return eventService.watchClubEventsInRange(
        clubId: clubId,
        start: start,
        endExclusive: endExclusive,
      );
    });

/// Matchs à domicile des 7 prochains jours de toutes les équipes du club
/// [clubId], avec classements (carrousel de la fiche club).
///
/// Un seul flux d'événements, un classement par équipe présente.
final clubHomeMatchesProvider = Provider.autoDispose
    .family<AsyncValue<List<ClubHomeMatch>>, String>((ref, clubId) {
      final eventsAsync = ref.watch(clubHomeEventsProvider(clubId));
      final teamsAsync = ref.watch(clubTeamsProvider(clubId));
      if (eventsAsync.hasError && !eventsAsync.hasValue) {
        return AsyncValue.error(eventsAsync.error!, eventsAsync.stackTrace!);
      }
      final events = eventsAsync.value;
      final teamList = teamsAsync.value;
      if (events == null || teamList == null) return const AsyncValue.loading();

      final teams = {for (final team in teamList) team.id: team};
      final now = DateTime.now();
      final preliminary = buildClubHomeMatches(
        events: events,
        teams: teams,
        standingsByTeam: const {},
        now: now,
      );
      final standingsByTeam = <String, PoolStandings?>{
        for (final team in {for (final match in preliminary) match.team})
          if (team.federation != null)
            team.id: ref
                .watch(teamStandingsProvider((clubId: clubId, teamId: team.id)))
                .value,
      };
      return AsyncValue.data(
        buildClubHomeMatches(
          events: events,
          teams: teams,
          standingsByTeam: standingsByTeam,
          now: now,
        ),
      );
    });
