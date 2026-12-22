import 'package:viro_team_v2/features/manual/models/manual_entry.dart';
import 'package:viro_team_v2/utils/search_key.dart';

/// Clé de recherche, avec une seule forme d'apostrophe (« l'équipe » tapé au
/// clavier trouve « l’équipe »).
String _key(String value) => searchKey(value).replaceAll('’', '\'');

/// Fiches de [entries] qui contiennent tous les mots de [query] (titre,
/// résumé, étapes ou mots-clés), sans tenir compte de la casse, des accents
/// ni de l'ordre. Requête vide : toutes les fiches.
List<ManualEntry> searchManualEntries(List<ManualEntry> entries, String query) {
  final words = _key(
    query,
  ).split(RegExp(r'\s+')).where((word) => word.isNotEmpty).toList();
  if (words.isEmpty) return entries;
  return [
    for (final entry in entries)
      if (_matchesAll(entry, words)) entry,
  ];
}

bool _matchesAll(ManualEntry entry, List<String> words) {
  final copy = entry.copy;
  final text = _key(
    [copy.title, copy.summary, ...copy.steps, ...copy.keywords].join(' '),
  );
  return words.every(text.contains);
}
