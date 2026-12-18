import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/features/club/widgets/club_rank_trend.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    MaterialApp(theme: ViroTheme.light, home: Scaffold(body: Center(child: child))),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('progression : 3e, flèche vers le haut et 1', (tester) async {
    await _pump(tester, const ClubRankTrend(rank: 3, movement: 1));
    expect(find.text('3e'), findsOneWidget);
    expect(find.byIcon(ViroIcons.arrowUpBold), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('couleurs de l’app : accent du club, pas de vert ni de rouge', (
    tester,
  ) async {
    await _pump(tester, const ClubRankTrend(rank: 3, movement: 1));
    final up = tester.widget<Icon>(find.byIcon(ViroIcons.arrowUpBold));
    expect(up.color, isNot(ViroColors.success));
    await _pump(tester, const ClubRankTrend(rank: 6, movement: -2));
    final down = tester.widget<Icon>(find.byIcon(ViroIcons.arrowDownBold));
    expect(down.color, isNot(ViroColors.error));
  });

  testWidgets('recul : flèche vers le bas et nombre de places', (tester) async {
    await _pump(tester, const ClubRankTrend(rank: 6, movement: -2));
    expect(find.byIcon(ViroIcons.arrowDownBold), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('stable ou inconnu : pas de flèche', (tester) async {
    await _pump(tester, const ClubRankTrend(rank: 1, movement: 0));
    expect(find.text('1er'), findsOneWidget);
    expect(find.byIcon(ViroIcons.arrowUpBold), findsNothing);
    expect(find.byIcon(ViroIcons.arrowDownBold), findsNothing);
    await _pump(tester, const ClubRankTrend(rank: 4));
    expect(find.byIcon(ViroIcons.arrowUpBold), findsNothing);
  });
}
