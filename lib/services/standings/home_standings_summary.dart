import 'package:viro_team_v2/models/team_federation.dart';
import 'package:viro_team_v2/services/standings/standings_switcher.dart';

/// Résumé d'un classement suivi, affiché dans la bande de la home.
class HomeStandingsSummary {
  const HomeStandingsSummary({
    required this.clubId,
    required this.teamId,
    required this.label,
    this.rank,
    this.movement = 0,
    this.changed = false,
  });

  final String clubId;

  /// Équipe dont on ouvre le classement.
  final String teamId;

  /// Nom de l'équipe (ou des équipes de la même poule).
  final String label;

  /// Position, `null` avant la première synchro ou si non classée.
  final int? rank;

  /// Places gagnées (> 0) ou perdues (< 0) cette semaine.
  final int movement;

  /// Le rang a changé depuis la dernière visite du classement.
  final bool changed;
}

/// Clé du dernier rang vu de [entry] : club et poule. Une nouvelle poule
/// repart sans rang vu.
String standingsSeenKey(StandingsEntry entry) =>
    '${entry.clubId}/${entry.primary.federation?.poolKey ?? entry.primary.id}';

/// Résume [entry] d'après son classement. [seenRank] : dernier rang vu ;
/// `null` (jamais ouvert) → « changé » si le rang a bougé cette semaine.
HomeStandingsSummary summarizeStandings({
  required StandingsEntry entry,
  required PoolStandings? standings,
  required int? seenRank,
}) {
  final rank = bestStandingRank(standings, entry.teamKeys);
  var movement = 0;
  for (final row in standings?.rows ?? const <PoolStandingRow>[]) {
    if (row.rank == rank && entry.teamKeys.contains(row.key)) {
      movement = row.rankMovement ?? 0;
      break;
    }
  }
  return HomeStandingsSummary(
    clubId: entry.clubId,
    teamId: entry.primary.id,
    label: entry.label,
    rank: rank,
    movement: movement,
    changed:
        rank != null && (seenRank == null ? movement != 0 : seenRank != rank),
  );
}

/// Classements de la home (un par équipe suivie, ordre stable) et celui
/// ouvert par le bloc « Classement ».
typedef HomeStandings = ({List<HomeStandingsSummary> items, int current});

/// Classement à ouvrir par défaut : [preferred] (le dernier consulté), sauf si lui
/// n'a pas changé et qu'un autre oui.
HomeStandingsSummary? pickHomeStandings(
  List<HomeStandingsSummary> summaries, {
  required ({String clubId, String teamId})? preferred,
}) {
  if (summaries.isEmpty) return null;
  final fallback = summaries.firstWhere(
    (item) =>
        item.clubId == preferred?.clubId && item.teamId == preferred?.teamId,
    orElse: () => summaries.first,
  );
  if (fallback.changed) return fallback;
  return summaries.firstWhere((item) => item.changed, orElse: () => fallback);
}
