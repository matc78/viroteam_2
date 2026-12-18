import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/utils/locker_trophy_display.dart';
import 'package:viro_team_v2/features/club/utils/team_showcase.dart';
import 'package:viro_team_v2/features/club/widgets/club_rank_trend.dart';
import 'package:viro_team_v2/features/club/widgets/club_team_band.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/widgets/common/viro_count_up.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    MaterialApp(theme: ViroTheme.light, home: Scaffold(body: child)),
  );
  await tester.pumpAndSettle();
}

TeamShowcaseData _data({
  String name = 'Seniors M',
  TeamShowcaseRank? rank = const TeamShowcaseRank(rank: 3, movement: 1),
  int? winStreak = 5,
  int? presence = 87,
  TeamShowcaseNextMatch? nextMatch,
  ClubEvent? nextTraining,
}) =>
    TeamShowcaseData(
      teamId: 't1',
      teamName: name,
      rank: rank,
      winStreak: winStreak,
      presencePercent: presence,
      playerCount: 18,
      nextMatch: nextMatch,
      nextTraining: nextTraining,
    );

/// Couleur de club de test (vert).
const _tone = Colors.green;

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  final match = TeamShowcaseNextMatch(
    event: ClubEvent(
      id: 'm1',
      clubId: 'c1',
      type: EventTypes.match,
      title: 'Match',
      date: DateTime(2026, 12, 19),
      startTime: '15:00',
    ),
    opponentName: 'Chaville',
    opponentRank: const TeamShowcaseRank(rank: 6, movement: -2),
  );

  testWidgets('trois chiffres, rang de l\'équipe et prochain match', (
    tester,
  ) async {
    var opened = false;
    await _pump(
      tester,
      ClubTeamBandPage(
        data: _data(nextMatch: match),
        onOpenMatch: (_) => opened = true,
        toneColor: _tone,
      ),
    );
    expect(find.byType(ViroCountUp), findsNWidgets(3));
    expect(find.text('Seniors M'), findsOneWidget);
    expect(find.byType(ClubRankTrend), findsNWidgets(2));
    expect(find.textContaining('Chaville'), findsOneWidget);
    // Date au-dessus de l'heure, deux lignes séparées.
    final day = find.text('Sam. 19 déc.');
    final time = find.text('15h00');
    expect(day, findsOneWidget);
    expect(time, findsOneWidget);
    expect(tester.getTopLeft(day).dy, lessThan(tester.getTopLeft(time).dy));
    await tester.tap(find.textContaining('Chaville'));
    expect(opened, isTrue);
  });

  testWidgets('série masquée : deux chiffres, centrés', (tester) async {
    await _pump(tester, ClubTeamBandPage(data: _data(winStreak: null), onOpenMatch: (_) {}, toneColor: _tone));
    expect(find.byType(ViroCountUp), findsNWidgets(2));
    final row = tester.widget<Row>(
      find.ancestor(of: find.byType(ViroCountUp).first, matching: find.byType(Row)).first,
    );
    expect(row.mainAxisAlignment, MainAxisAlignment.spaceEvenly);
  });

  testWidgets('sans rang ni match : ni pastille, ni ligne de match', (
    tester,
  ) async {
    await _pump(tester, ClubTeamBandPage(data: _data(rank: null), onOpenMatch: (_) {}, toneColor: _tone));
    expect(find.byType(ClubRankTrend), findsNothing);
    expect(find.text(AppCopy.clubLocker.opponentTbd), findsNothing);
  });

  testWidgets('nom long : ellipse, pastille de rang toujours là', (tester) async {
    await _pump(
      tester,
      ClubTeamBandPage(data: _data(name: 'Équipe ' * 12), onOpenMatch: (_) {}, toneColor: _tone),
    );
    final text = tester.widget<Text>(find.textContaining('Équipe'));
    expect(text.overflow, TextOverflow.ellipsis);
    expect(find.byType(ClubRankTrend), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('deux équipes, texte agrandi 1,5× : pas de débordement', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ViroTheme.light,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
          child: Scaffold(
            body: SingleChildScrollView(
              child: ClubTeamBand(
                count: 2,
                index: 0,
                onPageChanged: (_) {},
                toneColor: _tone,
                pageBuilder: (_, _) =>
                    ClubTeamBandPage(data: _data(nextMatch: match), onOpenMatch: (_) {}, toneColor: _tone),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('pager : points seulement à partir de deux équipes', (tester) async {
    Widget band(int count) => ClubTeamBand(
          count: count,
          index: 0,
          onPageChanged: (_) {},
          toneColor: _tone,
          pageBuilder: (_, i) => Text('page $i'),
        );
    await _pump(tester, band(2));
    expect(find.byType(PageView), findsOneWidget);
    expect(find.byKey(ClubTeamBand.dotsKey), findsOneWidget);
    await _pump(tester, band(1));
    expect(find.byKey(ClubTeamBand.dotsKey), findsNothing);
    expect(find.text('page 0'), findsOneWidget);
  });

  testWidgets('fond de la bande : teinte douce de la couleur du club', (
    tester,
  ) async {
    await _pump(
      tester,
      ClubTeamBand(
        count: 1,
        index: 0,
        onPageChanged: (_) {},
        toneColor: _tone,
        pageBuilder: (_, _) => const Text('page'),
      ),
    );
    final background = tester.widget<ColoredBox>(
      find.ancestor(of: find.text('page'), matching: find.byType(ColoredBox)).first,
    );
    expect(
      background.color,
      LockerTrophyDisplay.softBackground(_tone, ViroPalette.light),
    );
  });

  testWidgets('sans match : prochain entraînement, tap qui l\'ouvre', (
    tester,
  ) async {
    ClubEvent? opened;
    final training = ClubEvent(
      id: 't1',
      clubId: 'c1',
      type: EventTypes.training,
      title: 'Entraînement',
      date: DateTime(2026, 12, 22),
      startTime: '19:00',
    );
    await _pump(
      tester,
      ClubTeamBandPage(
        data: _data(nextTraining: training),
        onOpenMatch: (event) => opened = event,
        toneColor: _tone,
      ),
    );
    final copy = AppCopy.clubLocker;
    expect(find.text(copy.bandNextTraining), findsOneWidget);
    expect(find.text('19h00'), findsOneWidget);
    await tester.tap(find.text(copy.bandNextTraining));
    expect(opened, same(training));
  });

  testWidgets('ni match ni entraînement : « rien de prévu »', (tester) async {
    await _pump(
      tester,
      ClubTeamBandPage(data: _data(), onOpenMatch: (_) {}, toneColor: _tone),
    );
    expect(find.text(AppCopy.clubLocker.bandNothingPlanned), findsOneWidget);
  });
}
