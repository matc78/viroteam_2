import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/widgets/lists/club_menu_entry_list_tile.dart';

void main() {
  testWidgets('affiche le libellé et le compteur, et réagit au tap', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: ViroTheme.light,
        home: Scaffold(
          body: ClubMenuEntryListTile(
            label: 'Gérer les membres',
            icon: ViroIcons.groups,
            accentColor: Colors.blue,
            badgeCount: 3,
            onTap: () => taps++,
          ),
        ),
      ),
    );

    expect(find.text('Gérer les membres'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    await tester.tap(find.text('Gérer les membres'));
    expect(taps, 1);
  });

  testWidgets('sans compteur, aucune pastille', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ViroTheme.light,
        home: Scaffold(
          body: ClubMenuEntryListTile(
            label: 'Planning',
            icon: ViroIcons.calendar,
            accentColor: Colors.blue,
            onTap: () {},
          ),
        ),
      ),
    );

    expect(find.text('Planning'), findsOneWidget);
    expect(find.text('0'), findsNothing);
  });
}
