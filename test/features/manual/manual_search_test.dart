import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/features/manual/data/manual_catalog.dart';
import 'package:viro_team_v2/features/manual/services/manual_search.dart';

List<String> _search(String query) => [
  for (final entry in searchManualEntries(manualCatalog, query)) entry.id,
];

void main() {
  test('casse et accents ignorés', () {
    expect(_search('EVENEMENT'), contains('important_event'));
    expect(_search('événement'), _search('EVENEMENT'));
  });

  test('mots-clés pris en compte', () {
    expect(_search('excel'), ['import_members']);
  });

  test('tous les mots exigés, dans n\'importe quel ordre', () {
    expect(_search('sparring joueur'), contains('sparring'));
    expect(_search('joueur  sparring'), _search('sparring joueur'));
    expect(_search('sparring excel'), isEmpty);
  });

  test('apostrophe droite ou courbe', () {
    expect(_search('l\'équipe'), isNotEmpty);
    expect(_search('l\'équipe'), _search('l’équipe'));
  });

  test('requête blanche : tout ; sans résultat : vide', () {
    expect(_search('   '), hasLength(manualCatalog.length));
    expect(_search('zzz'), isEmpty);
  });
}
