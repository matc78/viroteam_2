import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:viro_team_v2/config/viro_standings.dart';
import 'package:viro_team_v2/config/viro_standings_band.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/standings/providers/standings_providers.dart';
import 'package:viro_team_v2/features/standings/widgets/home_standings_band.dart';
import 'package:viro_team_v2/features/standings/widgets/home_standings_band_block.dart';
import 'package:viro_team_v2/models/club_team.dart';
import 'package:viro_team_v2/models/team_federation.dart';
import 'package:viro_team_v2/services/standings/home_standings_summary.dart';
import 'package:viro_team_v2/services/standings/standings_switcher.dart';

HomeStandingsSummary _team(String id, {bool changed = false}) =>
    HomeStandingsSummary(
      clubId: 'c1',
      teamId: id,
      label: 'Équipe $id',
      rank: 3,
      movement: 1,
      changed: changed,
    );

Future<void> _pump(
  WidgetTester tester,
  HomeStandings? standings, {
  bool disableAnimations = false,
  ThemeData? theme,
}) async {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(
          body: HomeStandingsFrame(child: SizedBox.expand(key: Key('home'))),
        ),
      ),
      GoRoute(
        path: '/club/:clubId/teams/:teamId/standings',
        builder: (_, state) => Text('classement ${state.pathParameters}'),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [homeStandingsProvider.overrideWith((ref) => standings)],
      child: MaterialApp.router(
        theme: theme ?? ViroTheme.light,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(disableAnimations: disableAnimations),
          child: child!,
        ),
      ),
    ),
  );
}

double _offset(WidgetTester tester) =>
    tester.widget<ListView>(find.byType(ListView)).controller!.offset;

/// Avance de [seconds] par images de 50 ms.
Future<void> _run(WidgetTester tester, double seconds) async {
  for (var frame = 0; frame < seconds * 20; frame++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

StandingsBandTone _firstTone(WidgetTester tester) => tester
    .widget<HomeStandingsBandBlock>(find.byType(HomeStandingsBandBlock).first)
    .tone;

void main() {
  testWidgets('rang pas encore vu : défile vite et change de couleur', (
    tester,
  ) async {
    await _pump(tester, (items: [_team('a', changed: true)], current: 0));
    await tester.pump();
    final start = _offset(tester);
    final tone = _firstTone(tester);
    await _run(tester, 1);
    expect(_offset(tester) - start, closeTo(100, 6));
    expect(_firstTone(tester), tone);
    await _run(tester, 0.5);
    expect(_firstTone(tester), isNot(tone));
  });

  testWidgets('rien de nouveau : défile lentement, couleurs fixes', (
    tester,
  ) async {
    await _pump(tester, (items: [_team('a')], current: 0));
    await tester.pump();
    final start = _offset(tester);
    final tone = _firstTone(tester);
    await _run(tester, 3);
    expect(_offset(tester) - start, closeTo(105, 4));
    expect(_firstTone(tester), tone);
  });

  testWidgets('un tap ouvre l’équipe du bloc ; « Classement », celle par '
      'défaut', (tester) async {
    final standings = (items: [_team('a'), _team('b')], current: 1);
    await _pump(tester, standings);
    await tester.tap(find.text('Équipe a').first);
    await _run(tester, 1);
    expect(find.textContaining('teamId: a'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await _pump(tester, standings);
    await tester.tap(find.text('Classement').first);
    await _run(tester, 1);
    expect(find.textContaining('teamId: b'), findsOneWidget);
  });

  testWidgets('flèche à côté du rang : montée, descente, rien si stable', (
    tester,
  ) async {
    for (final (movement, icon) in [
      (2, ViroIcons.arrowUpBold),
      (-2, ViroIcons.arrowDownBold),
      (0, null),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await _pump(tester, (
        items: [
          HomeStandingsSummary(
            clubId: 'c1',
            teamId: 'a',
            label: 'Équipe a',
            rank: 3,
            movement: movement,
          ),
        ],
        current: 0,
      ));
      final arrows = tester
          .widgetList<ViroIcon>(find.byType(ViroIcon))
          .map((arrow) => arrow.icon)
          .toSet();
      expect(arrows, {?icon});
      expect(find.text('2'), icon == null ? findsNothing : findsWidgets);
    }
  });

  testWidgets('lecteur d’écran : un seul bouton, équipes et rangs', (
    tester,
  ) async {
    await _pump(tester, (
      items: [_team('a', changed: true), _team('b')],
      current: 0,
    ));
    expect(
      find.bySemanticsLabel(
        'Classement Équipe a, 3e, gagne 1 place cette semaine, nouveau. '
        'Classement Équipe b, 3e, gagne 1 place cette semaine',
      ),
      findsOneWidget,
    );
  });

  testWidgets('animations réduites : immobile, se fait glisser au doigt', (
    tester,
  ) async {
    await _pump(tester, (
      items: [_team('a', changed: true)],
      current: 0,
    ), disableAnimations: true);
    final start = _offset(tester);
    await _run(tester, 2);
    expect(_offset(tester), start);
    await tester.drag(find.byType(ListView), const Offset(-200, 0));
    await tester.pumpAndSettle();
    expect(_offset(tester), greaterThan(start));
  });

  testWidgets('nom très long et texte agrandi : pas de débord', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pump(tester, (items: [_team('nom ' * 40)], current: 0));
    await _run(tester, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bande fine, zone tactile ≥ 44, rien sans classement', (
    tester,
  ) async {
    await _pump(tester, (items: [_team('a')], current: 0));
    expect(
      tester.getTopLeft(find.byKey(const Key('home'))).dy,
      ViroStandings.bandTopGap + ViroStandings.bandHeight,
    );
    expect(
      tester.getSize(find.byType(HomeStandingsBand)).height,
      ViroSpacing.minTouchTarget,
    );
    expect(
      tester.getCenter(find.text('Équipe a').first).dy,
      closeTo(ViroStandings.bandTopGap + ViroStandings.bandHeight / 2, 1),
    );
    await tester.pumpWidget(const SizedBox());
    await _pump(tester, null);
    expect(find.byType(HomeStandingsBand), findsNothing);
    expect(tester.getTopLeft(find.byKey(const Key('home'))).dy, 0);
  });

  testWidgets('bleue sans nouveauté, rouge sinon, en clair et en sombre', (
    tester,
  ) async {
    for (final (theme, changed, palette) in [
      (ViroTheme.light, false, StandingsBandPalette.calmLight),
      (ViroTheme.light, true, StandingsBandPalette.newsLight),
      (ViroTheme.dark, false, StandingsBandPalette.calmDark),
      (ViroTheme.dark, true, StandingsBandPalette.newsDark),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await _pump(tester, (
        items: [_team('a', changed: changed)],
        current: 0,
      ), theme: theme);
      expect(_firstTone(tester), palette.tones.first);
    }
  });

  test('un tap marque vus les changements de toutes les équipes', () {
    SharedPreferences.setMockInitialValues({});
    final entries = [
      for (final id in ['a', 'b'])
        StandingsEntry(
          clubId: 'c1',
          teams: [
            ClubTeam(
              id: id,
              clubId: 'c1',
              name: id,
              federation: TeamFederationLink(
                provider: 'ffvb',
                teamKey: 'key-$id',
                teamName: id,
                url: 'https://ffvb/$id',
              ),
            ),
          ],
        ),
    ];
    final container = ProviderContainer(
      overrides: [
        authUidProvider.overrideWithValue('u1'),
        standingsGroupsProvider.overrideWithValue([
          StandingsClubGroup(clubId: 'c1', clubName: 'Club', entries: entries),
        ]),
      ],
    );
    addTearDown(container.dispose);
    container.read(standingsSeenRanksProvider.notifier).recordAll([
      _team('a', changed: true),
      _team('b', changed: true),
    ]);
    expect(container.read(standingsSeenRanksProvider), {
      for (final entry in entries) standingsSeenKey(entry): 3,
    });
  });

  testWidgets('un tap prévient la bande avant d’ouvrir le classement', (
    tester,
  ) async {
    var opened = 0;
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: HomeStandingsBand(
              standings: (items: [_team('a', changed: true)], current: 0),
              onOpened: () => opened++,
            ),
          ),
        ),
        GoRoute(
          path: '/club/:clubId/teams/:teamId/standings',
          builder: (_, _) => const Text('classement'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: ViroTheme.light, routerConfig: router),
    );
    await tester.tap(find.text('Équipe a').first);
    await _run(tester, 1);
    expect(opened, 1);
    expect(find.text('classement'), findsOneWidget);
  });

  test('texte lisible sur chaque ton (contraste ≥ 4,5)', () {
    for (final palette in [
      StandingsBandPalette.calmLight,
      StandingsBandPalette.calmDark,
      StandingsBandPalette.newsLight,
      StandingsBandPalette.newsDark,
    ]) {
      expect(palette.tones, hasLength(3));
      for (final tone in palette.tones) {
        final a = tone.background.computeLuminance() + 0.05;
        final b = tone.foreground.computeLuminance() + 0.05;
        expect(
          a > b ? a / b : b / a,
          greaterThanOrEqualTo(4.5),
          reason: '$tone',
        );
      }
    }
  });
}
