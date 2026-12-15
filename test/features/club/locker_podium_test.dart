import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/features/club/utils/locker_view.dart';
import 'package:viro_team_v2/features/club/widgets/locker_podium.dart';

void main() {
  LockerRow row(String id, int value, int? rank) => LockerRow(
        id: id,
        name: id,
        value: value,
        rank: rank,
        isMe: false,
      );

  Future<void> pump(WidgetTester tester, List<LockerRow> rows) {
    return tester.pumpWidget(
      MaterialApp(
        theme: ViroTheme.light,
        home: Scaffold(
          body: SingleChildScrollView(
            child: LockerPodium(
              trophy: LockerTrophy(key: LockerTrophyKey.presence, rows: rows),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('deux lignes classées : deux marches', (tester) async {
    await pump(tester, [row('Léo', 96, 1), row('Malik', 93, 2)]);

    expect(find.byType(LockerPodiumStep), findsNWidgets(2));
    expect(find.text('Léo'), findsOneWidget);
    expect(find.text('Malik'), findsOneWidget);
  });

  testWidgets('trois marches au plus, non classés exclus', (tester) async {
    await pump(tester, [
      row('Léo', 96, 1),
      row('Malik', 93, 2),
      row('Hugo', 90, 3),
      row('Sacha', 88, 4),
      row('Tom', 100, null),
    ]);

    expect(find.byType(LockerPodiumStep), findsNWidgets(3));
    expect(find.text('Sacha'), findsNothing);
    expect(find.text('Tom'), findsNothing);
  });
}
