import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/features/club/utils/locker_headliners.dart';
import 'package:viro_team_v2/features/club/utils/locker_trophy_display.dart';
import 'package:viro_team_v2/features/club/utils/locker_view.dart';
import 'package:viro_team_v2/features/club/widgets/locker_avatar.dart';
import 'package:viro_team_v2/features/club/widgets/locker_headliner_avatar.dart';
import 'package:viro_team_v2/features/club/widgets/locker_headliner_tie_avatar.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    MaterialApp(theme: ViroTheme.light, home: Scaffold(body: Center(child: child))),
  );
  await tester.pumpAndSettle();
}

void main() {
  _ringTests();

  testWidgets('prénom, nom court du trophée, tap', (tester) async {
    var tapped = false;
    await _pump(
      tester,
      LockerHeadlinerAvatar(
        headliner: const LockerHeadliner(
          key: LockerTrophyKey.presence,
          row: LockerRow(id: 'm1', name: 'Léo Martin', value: 96, isMe: false, rank: 1),
          isTeam: false,
        ),
        order: 0,
        play: true,
        onTap: () => tapped = true,
      ),
    );
    final name = find.text('Léo');
    final trophy = find.text(
      LockerTrophyDisplay.shortTitle(LockerTrophyKey.presence),
    );
    expect(name, findsOneWidget);
    expect(trophy, findsOneWidget);
    // Trophée en avant : au-dessus de l'avatar et du prénom.
    expect(tester.getTopLeft(trophy).dy, lessThan(tester.getTopLeft(name).dy));
    await tester.tap(find.byType(LockerHeadlinerAvatar));
    expect(tapped, isTrue);
  });

  testWidgets('équipe : nom d\'équipe en entier', (tester) async {
    await _pump(
      tester,
      LockerHeadlinerAvatar(
        headliner: const LockerHeadliner(
          key: LockerTrophyKey.tribe,
          row: LockerRow(id: 't1', name: 'U15 F', value: 22, isMe: false, rank: 1),
          isTeam: true,
        ),
        order: 0,
        play: false,
        onTap: () {},
      ),
    );
    expect(find.text('U15 F'), findsOneWidget);
  });

  testWidgets('ex aequo : « n joueurs » et mini-avatars, « +n » au-delà', (
    tester,
  ) async {
    LockerRow tied(String id) =>
        LockerRow(id: id, name: '$id X', value: 14, isMe: false, rank: 1);
    await _pump(
      tester,
      LockerHeadlinerAvatar(
        headliner: LockerHeadliner(
          key: LockerTrophyKey.convocations,
          row: tied('Achille'),
          coHolders: [for (final id in ['Alix', 'Elliot', 'Gabriel']) tied(id)],
          isTeam: false,
        ),
        order: 0,
        play: false,
        onTap: () {},
      ),
    );
    expect(find.text('4 joueurs'), findsOneWidget);
    expect(find.text('Achille'), findsNothing);
    expect(find.byType(LockerHeadlinerTieAvatar), findsOneWidget);
    expect(find.byType(LockerAvatar), findsNWidgets(2));
    expect(find.text('+2'), findsOneWidget);
  });
}

void _ringTests() {
  testWidgets('anneau à la couleur du trophée', (tester) async {
    await _pump(
      tester,
      LockerHeadlinerAvatar(
        headliner: const LockerHeadliner(
          key: LockerTrophyKey.presence,
          row: LockerRow(id: 'm1', name: 'Léo', value: 96, isMe: false, rank: 1),
          isTeam: false,
        ),
        order: 0,
        play: false,
        onTap: () {},
      ),
    );
    final gradients = tester
        .widgetList<Container>(find.byType(Container))
        .map((box) => box.decoration)
        .whereType<BoxDecoration>()
        .map((decoration) => decoration.gradient)
        .whereType<SweepGradient>();
    expect(gradients, isNotEmpty);
    final ringTone = ViroPalette.light.readableAccent(
      LockerTrophyDisplay.tone(LockerTrophyKey.presence),
    );
    expect(gradients.first.colors.first, ringTone);
  });
}
