import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/utils/opponent_rank.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/club_team.dart';
import 'package:viro_team_v2/models/locker_stats.dart';
import 'package:viro_team_v2/models/team_federation.dart';
import 'package:viro_team_v2/utils/date_format_fr.dart';

/// Rang au classement fédéral et places gagnées (> 0) ou perdues (< 0)
/// depuis la semaine précédente (`null` si inconnu).
class TeamShowcaseRank {
  const TeamShowcaseRank({required this.rank, this.movement});

  final int rank;
  final int? movement;
}

/// Prochain match de l'équipe et rang de l'adversaire s'il est sûr.
class TeamShowcaseNextMatch {
  const TeamShowcaseNextMatch({
    required this.event,
    required this.opponentName,
    this.opponentRank,
  });

  final ClubEvent event;

  /// Nom de l'adversaire, ou « Adversaire à venir ».
  final String opponentName;
  final TeamShowcaseRank? opponentRank;
}

/// Contenu de la bande « Ton équipe » de la fiche club.
class TeamShowcaseData {
  const TeamShowcaseData({
    required this.teamId,
    required this.teamName,
    required this.playerCount,
    this.rank,
    this.winStreak,
    this.presencePercent,
    this.nextMatch,
    this.nextTraining,
  });

  final String teamId;
  final String teamName;
  final TeamShowcaseRank? rank;

  /// Série de victoires de la saison ; `null` (masquée) si 0 ou inconnue.
  final int? winStreak;

  /// Présence de l'équipe sur 30 jours ; `null` sans convocation.
  final int? presencePercent;

  /// Effectif sans les sparrings.
  final int playerCount;
  final TeamShowcaseNextMatch? nextMatch;

  /// Prochain entraînement, seulement sans match à venir (la bande ne
  /// reste pas vide entre deux matchs).
  final ClubEvent? nextTraining;
}

/// Présence de l'équipe sur la fenêtre du vestiaire : somme des « oui » sur
/// la somme des convocations des joueurs, hors [coachIds] (même formule que
/// le trophée de l'équipe la plus assidue). `null` sans convocation.
int? teamPresencePercent(TeamLockerStats? stats, Set<String> coachIds) {
  if (stats == null) return null;
  var yes = 0;
  var convoked = 0;
  for (final MapEntry(:key, :value) in stats.players.entries) {
    if (coachIds.contains(key)) continue;
    yes += value.yes;
    convoked += value.convoked;
  }
  if (convoked == 0) return null;
  return (yes * 100 / convoked).round();
}

/// Prochain match non annulé de [events] qui n'a pas encore commencé à
/// [now] (voir [nextTeamEvent]).
ClubEvent? nextTeamMatch(Iterable<ClubEvent> events, DateTime now) =>
    nextTeamEvent(events, now, type: EventTypes.match);

/// Prochain événement de type [type] non annulé de [events] qui n'a pas
/// encore commencé à [now] ; un événement sans heure lisible reste à venir
/// toute sa journée.
ClubEvent? nextTeamEvent(
  Iterable<ClubEvent> events,
  DateTime now, {
  required String type,
}) {
  final today = DateTime(now.year, now.month, now.day);
  ClubEvent? best;
  DateTime? bestStart;
  for (final event in events) {
    if (event.type != type || event.canceled) continue;
    final day = DateTime(event.date.year, event.date.month, event.date.day);
    final timed = combineEventDateTime(event.date, event.startTime);
    if (timed == null ? day.isBefore(today) : timed.isBefore(now)) continue;
    final start = timed ?? day.add(const Duration(hours: 23, minutes: 59));
    if (bestStart == null || start.isBefore(bestStart)) {
      best = event;
      bestStart = start;
    }
  }
  return best;
}

/// Assemble la bande d'équipe de [team] : rang ([standings] et
/// `federation.teamKey`), série ([stats]), présence, effectif et prochain
/// match parmi [upcoming] (à défaut, le prochain entraînement).
TeamShowcaseData buildTeamShowcase({
  required ClubTeam team,
  TeamLockerStats? stats,
  PoolStandings? standings,
  Iterable<ClubEvent> upcoming = const [],
  required DateTime now,
}) {
  final teamKey = team.federation?.teamKey;
  final row = standings == null || teamKey == null
      ? null
      : standings.rowFor(teamKey);
  final sparrings = team.sparringIds.toSet();
  final streak = stats?.winStreak;
  final match = nextTeamMatch(upcoming, now);
  return TeamShowcaseData(
    teamId: team.id,
    teamName: team.name,
    rank: _rankOf(row),
    winStreak: streak == null || streak <= 0 ? null : streak,
    presencePercent: teamPresencePercent(stats, team.coachIds.toSet()),
    playerCount: team.playerIds.where((id) => !sparrings.contains(id)).length,
    nextMatch: match == null ? null : _nextMatch(match, standings),
    nextTraining: match == null
        ? nextTeamEvent(upcoming, now, type: EventTypes.training)
        : null,
  );
}

TeamShowcaseRank? _rankOf(PoolStandingRow? row) => row == null || row.rank <= 0
    ? null
    : TeamShowcaseRank(rank: row.rank, movement: row.rankMovement);

TeamShowcaseNextMatch _nextMatch(ClubEvent event, PoolStandings? standings) {
  final name = event.opponentName?.trim() ?? '';
  return TeamShowcaseNextMatch(
    event: event,
    opponentName: name.isEmpty ? AppCopy.clubLocker.opponentTbd : name,
    opponentRank: standings == null
        ? null
        : _rankOf(opponentRow(standings, event.opponentName)),
  );
}
