import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/features/club/utils/club_menu_sections.dart';
import 'package:viro_team_v2/features/club/widgets/club_menu_overlay.dart';
import 'package:viro_team_v2/widgets/common/viro_floating_icon_button.dart';

const _sections = [
  ClubMenuSection(
    title: 'Moi',
    entries: [
      ClubMenuEntry(action: ClubMenuAction.planning),
      ClubMenuEntry(action: ClubMenuAction.announcements),
    ],
  ),
  ClubMenuSection(
    title: 'Club',
    entries: [ClubMenuEntry(action: ClubMenuAction.members, badgeCount: 3)],
  ),
];

Widget _host(ValueChanged<ClubMenuAction> onSelect) => MaterialApp(
  theme: ViroTheme.light,
  home: Scaffold(
    body: Stack(
      children: [
        const SizedBox.expand(),
        ClubMenuOverlay(
          sections: _sections,
          accentColor: Colors.blue,
          onSelect: onSelect,
        ),
      ],
    ),
  ),
);

void main() {
  testWidgets('tap sur le bouton ouvre, tap sur le voile ferme', (tester) async {
    await tester.pumpWidget(_host((_) {}));
    expect(find.text('Planning'), findsNothing);

    await tester.tap(find.byType(ViroFloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('Planning'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);

    await tester.tapAt(const Offset(20, 100));
    await tester.pumpAndSettle();
    expect(find.text('Planning'), findsNothing);
  });

  testWidgets('tap sur le bouton ouvert ferme', (tester) async {
    await tester.pumpWidget(_host((_) {}));
    await tester.tap(find.byType(ViroFloatingActionButton));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(ViroFloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('Planning'), findsNothing);
  });

  testWidgets('retour système ferme', (tester) async {
    await tester.pumpWidget(_host((_) {}));
    await tester.tap(find.byType(ViroFloatingActionButton));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Planning'), findsNothing);
  });

  testWidgets('entrée tapée : onSelect(action) puis fermeture', (tester) async {
    ClubMenuAction? selected;
    await tester.pumpWidget(_host((action) => selected = action));
    await tester.tap(find.byType(ViroFloatingActionButton));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Annonces'));
    await tester.pumpAndSettle();
    expect(selected, ClubMenuAction.announcements);
    expect(find.text('Annonces'), findsNothing);
  });
}
