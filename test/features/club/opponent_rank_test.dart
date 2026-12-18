import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/features/club/utils/opponent_rank.dart';
import 'package:viro_team_v2/models/team_federation.dart';

PoolStandings _standings(List<(String, int)> rows) => PoolStandings(
      myTeamKey: 'nous',
      rows: [
        for (final (name, rank) in rows)
          PoolStandingRow(key: name, rank: rank, name: name),
      ],
    );

void main() {
  group('normalizeTeamName', () {
    test('minuscules, sans accents ni ponctuation superflue', () {
      expect(normalizeTeamName('  Étoile-Sportive  d\'Ôrléans. '),
          'etoile sportive d orleans');
    });
  });

  group('opponentRow', () {
    test('« Lyon B » est apparié à « LYON  B »', () {
      final row = opponentRow(_standings([('LYON  B', 3), ('Paris', 1)]), 'Lyon B');
      expect(row?.rank, 3);
    });

    test('« Lyon BC 2 » ne correspond pas à « Lyon BC » : null', () {
      final standings = _standings([('Lyon BC', 2)]);
      expect(opponentRow(standings, 'Lyon BC 2'), isNull);
    });

    test('deux lignes homonymes : null', () {
      final standings = _standings([('Lyon B', 2), ('LYON B', 5)]);
      expect(opponentRow(standings, 'Lyon B'), isNull);
    });

    test('nom absent ou vide : null', () {
      final standings = _standings([('Lyon B', 2)]);
      expect(opponentRow(standings, null), isNull);
      expect(opponentRow(standings, '  '), isNull);
    });
  });
}
