import 'package:viro_team_v2/models/team_federation.dart';

const _accentFolds = <String, String>{
  'à': 'a',
  'â': 'a',
  'ä': 'a',
  'á': 'a',
  'ã': 'a',
  'ç': 'c',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'î': 'i',
  'ï': 'i',
  'í': 'i',
  'ô': 'o',
  'ö': 'o',
  'ó': 'o',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ú': 'u',
  'ÿ': 'y',
  'ñ': 'n',
  'œ': 'oe',
  'æ': 'ae',
};

/// Nom d'équipe comparable : minuscules, sans accents, ponctuation et
/// espaces multiples réduits à un seul espace, sans espace en bord.
String normalizeTeamName(String raw) {
  final folded = StringBuffer();
  for (final rune in raw.toLowerCase().runes) {
    final char = String.fromCharCode(rune);
    folded.write(_accentFolds[char] ?? char);
  }
  return folded
      .toString()
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .trim();
}

/// Ligne de [standings] de l'adversaire [opponentName] : égalité stricte des
/// noms normalisés (« Lyon BC 2 » ne correspond pas à « Lyon BC »).
///
/// Retourne `null` si le nom est absent, ou si zéro ou plusieurs lignes
/// correspondent (homonymes : on ne devine pas).
PoolStandingRow? opponentRow(PoolStandings standings, String? opponentName) {
  if (opponentName == null) return null;
  final wanted = normalizeTeamName(opponentName);
  if (wanted.isEmpty) return null;
  PoolStandingRow? found;
  for (final row in standings.rows) {
    if (normalizeTeamName(row.name) != wanted) continue;
    if (found != null) return null;
    found = row;
  }
  return found;
}
