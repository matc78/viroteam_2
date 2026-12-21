import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/models/team_federation.dart';
import 'package:viro_team_v2/services/federation/federation_provider.dart';
import 'package:viro_team_v2/widgets/common/viro_card.dart';
import 'package:viro_team_v2/widgets/common/viro_rank_badge.dart';
import 'package:viro_team_v2/widgets/lists/team_standing_highlights.dart';
import 'package:viro_team_v2/widgets/lists/team_standing_list_tile.dart';

void main() {
  testWidgets('TeamStandingListTile affiche rang, nom lisible et stats', (
    tester,
  ) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: ViroTheme.light,
        home: Scaffold(
          body: TeamStandingListTile(
            row: const PoolStandingRow(
              key: 'usm-de-viroflay',
              rank: 3,
              name: 'USM DE VIROFLAY',
              points: 7,
              played: 4,
              won: 3,
              lost: 1,
            ),
            isMyTeam: true,
            accentColor: Colors.deepOrange,
            onTap: () => tapped = true,
          ),
        ),
      ),
    );

    // Rang 3 (médaille de bronze) et 3 victoires.
    expect(find.text('3'), findsNWidgets(2));
    expect(find.byType(ViroRankBadge), findsOneWidget);
    expect(find.text('USM de Viroflay'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
    await tester.pumpAndSettle();
    await tester.tap(find.text('USM de Viroflay'));
    expect(tapped, isTrue);
  });

  Future<void> pumpDrawRow(WidgetTester tester, {required bool allowsDraws}) {
    return tester.pumpWidget(
      MaterialApp(
        theme: ViroTheme.light,
        home: Scaffold(
          body: TeamStandingListTile(
            row: const PoolStandingRow(
              key: 'k',
              rank: 9,
              name: 'EQUIPE',
              points: 40,
              played: 41,
              won: 42,
              drawn: 43,
              lost: 44,
            ),
            isMyTeam: false,
            accentColor: Colors.deepOrange,
            allowsDraws: allowsDraws,
            onTap: () {},
          ),
        ),
      ),
    );
  }

  testWidgets('avec nuls : la tuile affiche la colonne N', (tester) async {
    await pumpDrawRow(tester, allowsDraws: true);
    expect(find.text('43'), findsOneWidget);
    expect(find.text('42'), findsOneWidget);
    expect(find.text('44'), findsOneWidget);
  });

  testWidgets('FFR : la tuile affiche la colonne N', (tester) async {
    await pumpDrawRow(
      tester,
      allowsDraws: FederationProvider.ffr.allowsDraws,
    );
    expect(find.text('43'), findsOneWidget);
  });

  testWidgets('sans nuls : la tuile n’affiche pas les nuls', (tester) async {
    await pumpDrawRow(tester, allowsDraws: false);
    expect(find.text('43'), findsNothing);
    expect(find.text('42'), findsOneWidget);
  });

  testWidgets('le libellé accessible inclut les nuls seulement si permis', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpDrawRow(tester, allowsDraws: true);
    expect(find.bySemanticsLabel(RegExp('43 nuls')), findsOneWidget);
    await pumpDrawRow(tester, allowsDraws: false);
    await tester.pump();
    expect(find.bySemanticsLabel(RegExp('nuls')), findsNothing);
    handle.dispose();
  });

  testWidgets('entrée en cascade : la ligne apparaît puis reste visible', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ViroTheme.light,
        home: const Scaffold(
          body: TeamStandingListTile(
            row: PoolStandingRow(key: 'k', rank: 7, name: 'EQUIPE'),
            isMyTeam: false,
            accentColor: Colors.deepOrange,
            entranceIndex: 5,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final opacity = tester.widget<Opacity>(
      find.ancestor(of: find.text('Equipe'), matching: find.byType(Opacity)),
    );
    expect(opacity.opacity, 1);
  });

  testWidgets('ligne reconstruite après l’entrée : visible d’emblée', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ViroTheme.light,
        home: const Scaffold(
          body: TeamStandingListTile(
            row: PoolStandingRow(key: 'k', rank: 1, name: 'EQUIPE'),
            isMyTeam: false,
            accentColor: Colors.deepOrange,
            entranceIndex: 12,
            animateEntrance: false,
          ),
        ),
      ),
    );
    final opacity = tester.widget<Opacity>(
      find.ancestor(of: find.text('Equipe'), matching: find.byType(Opacity)),
    );
    expect(opacity.opacity, 1);
    // Pas d'éclat de médaille rejoué : rien ne reste à animer.
    expect(tester.hasRunningAnimations, isFalse);
  });

  Future<void> pumpMovement(
    WidgetTester tester,
    int? previousRank, {
    bool showMovement = true,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        theme: ViroTheme.light,
        home: Scaffold(
          body: TeamStandingListTile(
            row: PoolStandingRow(
              key: 'k',
              rank: 4,
              name: 'EQUIPE',
              previousRank: previousRank,
            ),
            isMyTeam: false,
            accentColor: Colors.blue,
            animateEntrance: false,
            showMovement: showMovement,
            onTap: () {},
          ),
        ),
      ),
    );
  }

  testWidgets('pastille d’évolution à gauche, hors de la tuile', (
    tester,
  ) async {
    await pumpMovement(tester, 6);
    final arrow = find.byIcon(ViroIcons.arrowUpBold);
    expect(arrow, findsOneWidget);
    expect(
      find.ancestor(of: arrow, matching: find.byType(ViroCard)),
      findsNothing,
    );
    expect(
      tester.getCenter(arrow).dx,
      lessThan(tester.getTopLeft(find.byType(ViroCard)).dx),
    );
  });

  testWidgets('sans colonne d’évolution : pas de pastille', (tester) async {
    await pumpMovement(tester, 6, showMovement: false);
    expect(find.byIcon(ViroIcons.arrowUpBold), findsNothing);
  });

  testWidgets('TeamStandingListTile : flèche de la semaine', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpMovement(tester, 6);
    expect(find.byIcon(ViroIcons.arrowUpBold), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('gagne 2 places cette semaine')),
      findsOneWidget,
    );
    semantics.dispose();

    await pumpMovement(tester, 3);
    expect(find.byIcon(ViroIcons.arrowDownBold), findsOneWidget);

    await pumpMovement(tester, null);
    expect(find.byIcon(ViroIcons.arrowUpBold), findsNothing);
    expect(find.byIcon(ViroIcons.arrowDownBold), findsNothing);
    expect(find.byIcon(ViroIcons.minusBold), findsNothing);
  });

  testWidgets('TeamStandingListTile : trait « stable » si le rang ne bouge pas', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpMovement(tester, 4);
    expect(find.byIcon(ViroIcons.minusBold), findsOneWidget);
    expect(find.byIcon(ViroIcons.arrowUpBold), findsNothing);
    expect(find.byIcon(ViroIcons.arrowDownBold), findsNothing);
    expect(
      find.bySemanticsLabel(RegExp('stable cette semaine')),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('TeamStandingListTile : satellite « +n » et cadre de mon équipe', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    Future<void> pump({required bool isMyTeam, int? pointsGain}) =>
        tester.pumpWidget(
          MaterialApp(
            theme: ViroTheme.dark,
            home: Scaffold(
              body: TeamStandingListTile(
                row: const PoolStandingRow(
                  key: 'k',
                  rank: 2,
                  name: 'USM DE VIROFLAY',
                  points: 15,
                ),
                isMyTeam: isMyTeam,
                accentColor: Colors.deepOrange,
                onTap: () {},
                pointsGain: pointsGain,
              ),
            ),
          ),
        );

    await pump(isMyTeam: true, pointsGain: 3);
    await tester.pumpAndSettle();
    expect(find.text('+3'), findsOneWidget);
    expect(find.byType(StandingMyTeamFrame), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('3 points pris cette semaine')),
      findsOneWidget,
    );

    await pump(isMyTeam: false, pointsGain: -1);
    await tester.pumpAndSettle();
    expect(find.text('−1'), findsOneWidget);
    expect(find.byType(StandingMyTeamFrame), findsNothing);

    await pump(isMyTeam: false);
    expect(find.byType(StandingPointsGainBadge), findsNothing);
    semantics.dispose();
  });
}
