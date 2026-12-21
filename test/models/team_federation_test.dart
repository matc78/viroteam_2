import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/models/team_federation.dart';
import 'package:viro_team_v2/services/federation/federation_provider.dart';

void main() {
  test('PoolStandingRow.fromMap lit les champs hand', () {
    final row = PoolStandingRow.fromMap({
      'key': 'a',
      'rank': 1,
      'name': 'A',
      'drawn': 1,
      'scoreFor': 222,
      'scoreAgainst': 216,
      'recentResults': ['win', 'win', 'draw', 'draw', 'loss', 'bidon'],
    });
    expect(row.drawn, 1);
    expect(row.scoreFor, 222);
    expect(row.scoreAgainst, 216);
    expect(row.recentResults, [
      MatchOutcome.win,
      MatchOutcome.win,
      MatchOutcome.draw,
      MatchOutcome.draw,
      MatchOutcome.loss,
    ]);
  });

  test('ligne volley sans ces clés : 0 et liste vide', () {
    final row = PoolStandingRow.fromMap({'key': 'a', 'rank': 1, 'name': 'A'});
    expect(row.drawn, 0);
    expect(row.scoreFor, 0);
    expect(row.scoreAgainst, 0);
    expect(row.bonusOffensive, 0);
    expect(row.bonusDefensive, 0);
    expect(row.recentResults, isEmpty);
  });

  test('PoolStandingRow.fromMap lit les bonus rugby', () {
    final row = PoolStandingRow.fromMap({
      'key': 'a',
      'rank': 1,
      'name': 'A',
      'bonusOffensive': 3,
      'bonusDefensive': 1,
    });
    expect(row.bonusOffensive, 3);
    expect(row.bonusDefensive, 1);
  });

  test('PoolStandingRow.rankMovement : places gagnées ou perdues', () {
    PoolStandingRow row(Object? previous) => PoolStandingRow.fromMap({
      'key': 'a',
      'rank': 3,
      'name': 'A',
      'previousRank': previous,
    });
    expect(row(5).rankMovement, 2);
    expect(row(1).rankMovement, -2);
    expect(row(3).rankMovement, 0);
    expect(row(null).rankMovement, isNull);
  });

  test('PoolStandings.hasRankMovement : vrai dès qu’une équipe a un rang de '
      'référence', () {
    PoolStandings pool(List<int?> previous) => PoolStandings(
      myTeamKey: 'a',
      rows: [
        for (var i = 0; i < previous.length; i++)
          PoolStandingRow(
            key: 'k$i',
            rank: i + 1,
            name: 'T$i',
            previousRank: previous[i],
          ),
      ],
    );
    expect(pool([null, null]).hasRankMovement, isFalse);
    expect(pool([null, 2]).hasRankMovement, isTrue);
    expect(pool([1, 2]).hasRankMovement, isTrue);
  });

  test('PoolStandings.pointsGainAt : « +n » pendant 7 jours après le gel', () {
    final frozenAt = DateTime(2026, 12, 20, 18);
    const gained = PoolStandingRow(
      key: 'a',
      rank: 2,
      name: 'A',
      points: 15,
      previousPoints: 12,
    );
    const unchanged = PoolStandingRow(
      key: 'b',
      rank: 1,
      name: 'B',
      points: 18,
      previousPoints: 18,
    );
    const unknown = PoolStandingRow(key: 'c', rank: 3, name: 'C', points: 9);
    final pool = PoolStandings(
      myTeamKey: 'a',
      rows: const [unchanged, gained, unknown],
      rankFrozenAt: frozenAt,
    );
    final nextDay = frozenAt.add(const Duration(days: 1));
    expect(pool.pointsGainAt(gained, nextDay), 3);
    expect(pool.pointsGainAt(unchanged, nextDay), isNull);
    expect(pool.pointsGainAt(unknown, nextDay), isNull);
    expect(
      pool.pointsGainAt(gained, frozenAt.add(const Duration(days: 7))),
      isNull,
    );
    expect(
      const PoolStandings(myTeamKey: 'a', rows: [gained]).pointsGainAt(
        gained,
        nextDay,
      ),
      isNull,
    );
  });

  test('FederationMatchScore : nul, victoire, forfait', () {
    expect(const FederationMatchScore(us: 28, them: 28).isDraw, isTrue);
    expect(const FederationMatchScore(us: 29, them: 28).isDraw, isFalse);
    expect(const FederationMatchScore(us: 29, them: 28).isWin, isTrue);
    expect(
      const FederationMatchScore(us: 0, them: 0, forfeitByUs: true).isDraw,
      isFalse,
    );
  });

  test('TeamFederationLink.providerKind', () {
    final link = TeamFederationLink.fromMap({
      'provider': 'ffhb',
      'teamKey': 'k',
    });
    expect(link?.providerKind, FederationProvider.ffhb);
    expect(
      const TeamFederationLink(
        provider: 'x',
        teamKey: 'k',
        teamName: 'k',
      ).providerKind,
      isNull,
    );
  });
}
