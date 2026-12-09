import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/models/match_lineup.dart';
import 'package:viro_team_v2/widgets/common/viro_avatar_stack.dart';
import 'package:viro_team_v2/widgets/lists/match_lineup_list_tile.dart';

void main() {
  const lineup = SavedLineup(
    id: 'l1',
    name: 'Six de base',
    nameKey: 'six de base',
  );

  const avatars = [
    ViroAvatarStackItem(label: 'JD', tone: ViroAvatarTone.normal),
    ViroAvatarStackItem(label: '?', tone: ViroAvatarTone.unavailable),
  ];

  testWidgets('affiche le nom, le badge non dispo et la pastille ?', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MatchLineupListTile(
            lineup: lineup,
            avatars: avatars,
            warnings: (unavailable: 1, unconfirmed: 0),
            onLoad: () {},
            onDelete: () {},
            confirmingDelete: false,
            onCancelDelete: () {},
            onConfirmDelete: () {},
          ),
        ),
      ),
    );

    expect(find.text('Six de base'), findsOneWidget);
    expect(find.text(AppCopy.lineup.unavailableBadge(1)), findsOneWidget);
    expect(find.textContaining('non confirm'), findsNothing);
    expect(find.text(AppCopy.lineup.unknownMemberInitial), findsOneWidget);
  });

  testWidgets('tap corbeille appelle onDelete', (tester) async {
    var deleted = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MatchLineupListTile(
            lineup: lineup,
            avatars: avatars,
            warnings: (unavailable: 0, unconfirmed: 0),
            onLoad: () {},
            onDelete: () => deleted = true,
            confirmingDelete: false,
            onCancelDelete: () {},
            onConfirmDelete: () {},
          ),
        ),
      ),
    );

    await tester.tap(find.bySemanticsLabel(AppCopy.lineup.deleteTooltip));
    await tester.pump();
    expect(deleted, isTrue);
  });

  testWidgets('mode confirmation affiche le texte définitif', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MatchLineupListTile(
            lineup: lineup,
            avatars: avatars,
            warnings: (unavailable: 0, unconfirmed: 0),
            onLoad: () {},
            onDelete: () {},
            confirmingDelete: true,
            onCancelDelete: () {},
            onConfirmDelete: () {},
          ),
        ),
      ),
    );

    expect(
      find.text(AppCopy.lineup.deleteConfirm(lineup.name)),
      findsOneWidget,
    );
    expect(find.text(AppCopy.lineup.cancelDelete), findsOneWidget);
    expect(find.text(AppCopy.lineup.confirmDelete), findsOneWidget);
  });
}
