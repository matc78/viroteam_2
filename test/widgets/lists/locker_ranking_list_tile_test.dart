import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/widgets/lists/locker_ranking_list_tile.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    int? rank = 3,
    bool isMe = false,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        theme: ViroTheme.light,
        home: Scaffold(
          body: LockerRankingListTile(
            rank: rank,
            name: 'Léo',
            valueLabel: '96 %',
            barFraction: 0.8,
            isMe: isMe,
          ),
        ),
      ),
    );
  }

  testWidgets('LockerRankingListTile : rang, nom et valeur', (tester) async {
    await pump(tester);

    expect(find.text('3'), findsOneWidget);
    expect(find.text('Léo'), findsOneWidget);
    expect(find.text('96 %'), findsOneWidget);
    expect(find.byKey(LockerRankingListTile.meHighlightKey), findsNothing);
  });

  testWidgets('LockerRankingListTile : ma ligne est teintée', (tester) async {
    await pump(tester, isMe: true);

    expect(find.byKey(LockerRankingListTile.meHighlightKey), findsOneWidget);
  });

  testWidgets('LockerRankingListTile : hors classement', (tester) async {
    await pump(tester, rank: null);

    expect(find.text(AppCopy.clubLocker.unrankedMark), findsOneWidget);
    expect(find.text(AppCopy.clubLocker.notEnoughGames), findsOneWidget);
    expect(find.text('96 %'), findsNothing);
  });
}
