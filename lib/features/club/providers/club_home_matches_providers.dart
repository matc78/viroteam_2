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

/// Début de l'événement : le jour de [ClubEvent.date] à l'heure `HH:mm` de
/// [ClubEvent.startTime] si elle est lisible, sinon [ClubEvent.date] telle
/// quelle.
DateTime _eventStart(ClubEvent event) {
  final parts = event.startTime?.split(':');
  if (parts == null || parts.length < 2) return event.date;
  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
  if (hour == null || minute == null) return event.date;
  return DateTime(
    event.date.year,
    event.date.month,
    event.date.day,
    hour,
    minute,
  );
}

/// Matchs à domicile non annulés dont le début est dans [now, now + 7 j),
/// triés par début, avec rangs de classement de l'équipe et de l'adversaire.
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
  final candidates = <({ClubEvent event, ClubTeam team, DateTime start})>[];
  for (final event in events) {
    if (event.type != EventTypes.match ||
        event.matchVenue != MatchVenues.home ||
        event.canceled) {
      continue;
    }
    final start = _eventStart(event);
    if (start.isBefore(now) || !start.isBefore(windowEnd)) continue;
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
final _clubHomeEventsProvider = StreamProvider.autoDispose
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
  final eventsAsync = ref.watch(_clubHomeEventsProvider(clubId));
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
            .watch(
              teamStandingsProvider((clubId: clubId, teamId: team.id)),
            )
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
