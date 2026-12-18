import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/widgets/lists/locker_clicker_record_list_tile.dart';

void main() {
  Future<void> pump(WidgetTester tester, {bool isMe = false}) {
    return tester.pumpWidget(
      MaterialApp(
        theme: ViroTheme.light,
        home: Scaffold(
          body: LockerClickerRecordListTile(
            rank: 2,
            name: 'Léo',
            best: 87,
            isMe: isMe,
          ),
        ),
      ),
    );
  }

  testWidgets('tuile de record : rang, nom, record et libellé unique', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final copy = AppCopy.clubLocker;
    await pump(tester);

    expect(find.text('2'), findsOneWidget);
    expect(find.text('Léo'), findsOneWidget);
    expect(find.text(copy.tapsValue(87)), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        copy.rankingRowSemantics(2, 'Léo', copy.tapsValue(87)),
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(LockerClickerRecordListTile.meHighlightKey),
      findsNothing,
    );
    semantics.dispose();
  });

  testWidgets('tuile de record : ma ligne est teintée', (tester) async {
    await pump(tester, isMe: true);

    expect(
      find.byKey(LockerClickerRecordListTile.meHighlightKey),
      findsOneWidget,
    );
  });
}
