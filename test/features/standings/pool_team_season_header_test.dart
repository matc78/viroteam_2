import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/features/standings/widgets/pool_team_season_header.dart';
import 'package:viro_team_v2/models/team_federation.dart';
import 'package:viro_team_v2/services/federation/federation_provider.dart';
import 'package:viro_team_v2/services/standings/pool_team_season.dart';

PoolTeamSeason _season(String teamKey, FederationProvider provider) {
  return buildPoolTeamSeason(
    standings: const PoolStandings(myTeamKey: 'nous', rows: []),
    matches: [
      PoolMatch(
        code: 'M1',
        round: 1,
        date: DateTime(2026, 10, 3),
        homeKey: 'nous',
        homeName: 'NOUS',
        awayKey: 'eux',
        awayName: 'EUX',
        score: const PoolMatchScore(home: 30, away: 25),
      ),
    ],
    teamKey: teamKey,
    provider: provider,
  )!;
}

PoolTeamSeason _seasonWithScores({
  required FederationProvider provider,
  required int scoreFor,
  required int scoreAgainst,
  int bonusOffensive = 0,
  int bonusDefensive = 0,
}) {
  return buildPoolTeamSeason(
    standings: PoolStandings(
      myTeamKey: 'nous',
      provider: provider,
      rows: [
        PoolStandingRow(
          key: 'nous',
          rank: 1,
          name: 'NOUS',
          scoreFor: scoreFor,
          scoreAgainst: scoreAgainst,
          bonusOffensive: bonusOffensive,
          bonusDefensive: bonusDefensive,
        ),
      ],
    ),
    matches: const [],
    teamKey: 'nous',
    provider: provider,
  )!;
}

Future<void> _pump(WidgetTester tester, PoolTeamSeason season) {
  return tester.pumpWidget(
    MaterialApp(
      theme: ViroTheme.light,
      home: Scaffold(
        body: SingleChildScrollView(
          child: PoolTeamSeasonHeader(season: season, accent: Colors.blue),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('adversaire au hand : pas de bilan domicile / extérieur', (
    tester,
  ) async {
    await _pump(tester, _season('eux', FederationProvider.ffhb));
    expect(find.text('Domicile'), findsNothing);
    expect(find.text('Extérieur'), findsNothing);
  });

  testWidgets('notre équipe au hand : bilans domicile / extérieur', (
    tester,
  ) async {
    await _pump(tester, _season('nous', FederationProvider.ffhb));
    expect(find.text('Domicile'), findsOneWidget);
    expect(find.text('Extérieur'), findsOneWidget);
  });

  testWidgets('adversaire au volley : bilans domicile / extérieur', (
    tester,
  ) async {
    await _pump(tester, _season('eux', FederationProvider.ffvb));
    expect(find.text('Domicile'), findsOneWidget);
  });

  testWidgets('saison FFR : points marqués et ligne de bonus', (tester) async {
    await _pump(
      tester,
      _seasonWithScores(
        provider: FederationProvider.ffr,
        scoreFor: 216,
        scoreAgainst: 150,
        bonusOffensive: 3,
        bonusDefensive: 1,
      ),
    );
    expect(find.text('Points marqués'), findsOneWidget);
    // Scores dans un Text.rich (« 216 - 150 »).
    expect(find.textContaining('216'), findsOneWidget);
    expect(find.textContaining('150'), findsOneWidget);
    expect(find.text('BO 3 · BD 1'), findsOneWidget);
  });

  testWidgets('saison hand : buts, pas de ligne de bonus', (tester) async {
    await _pump(
      tester,
      _seasonWithScores(
        provider: FederationProvider.ffhb,
        scoreFor: 222,
        scoreAgainst: 216,
      ),
    );
    expect(find.text('Buts'), findsOneWidget);
    expect(find.textContaining('BO'), findsNothing);
  });

  testWidgets('section Salles absente en ffr, présente en ffhb', (tester) async {
    await _pump(tester, _season('nous', FederationProvider.ffr));
    expect(find.text('Salles'), findsNothing);

    await _pump(tester, _season('nous', FederationProvider.ffhb));
    expect(find.text('Salles'), findsOneWidget);
  });
}
