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

  const zoneAvatars = {
    4: ViroAvatarStackItem(label: 'JD', tone: ViroAvatarTone.normal),
    1: ViroAvatarStackItem(label: '?', tone: ViroAvatarTone.unavailable),
  };
  const liberoAvatar = ViroAvatarStackItem(
    label: 'LB',
    tone: ViroAvatarTone.libero,
    pending: true,
  );

  testWidgets('affiche le nom, le badge non dispo et la pastille ?', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MatchLineupListTile(
            lineup: lineup,
            zoneAvatars: zoneAvatars,
            liberoAvatar: liberoAvatar,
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
    expect(find.text('JD'), findsOneWidget);
    expect(find.text('LB'), findsOneWidget);
  });

  testWidgets('badge orange présent quand unconfirmed > 0', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MatchLineupListTile(
            lineup: lineup,
            zoneAvatars: zoneAvatars,
            liberoAvatar: liberoAvatar,
            warnings: (unavailable: 0, unconfirmed: 2),
            onLoad: () {},
            onDelete: () {},
            confirmingDelete: false,
            onCancelDelete: () {},
            onConfirmDelete: () {},
          ),
        ),
      ),
    );

    expect(find.text(AppCopy.lineup.unconfirmedBadge(2)), findsOneWidget);
  });

  testWidgets('tap sur la tuile appelle onLoad', (tester) async {
    var loaded = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MatchLineupListTile(
            lineup: lineup,
            zoneAvatars: zoneAvatars,
            liberoAvatar: liberoAvatar,
            warnings: (unavailable: 0, unconfirmed: 0),
            onLoad: () => loaded = true,
            onDelete: () {},
            confirmingDelete: false,
            onCancelDelete: () {},
            onConfirmDelete: () {},
          ),
        ),
      ),
    );

    await tester.tap(find.text('Six de base'));
    await tester.pump();
    expect(loaded, isTrue);
  });

  testWidgets('tap corbeille appelle onDelete', (tester) async {
    var deleted = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MatchLineupListTile(
            lineup: lineup,
            zoneAvatars: zoneAvatars,
            liberoAvatar: liberoAvatar,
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
            zoneAvatars: zoneAvatars,
            liberoAvatar: liberoAvatar,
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

  testWidgets('Annuler appelle onCancelDelete', (tester) async {
    var cancelled = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MatchLineupListTile(
            lineup: lineup,
            zoneAvatars: zoneAvatars,
            liberoAvatar: liberoAvatar,
            warnings: (unavailable: 0, unconfirmed: 0),
            onLoad: () {},
            onDelete: () {},
            confirmingDelete: true,
            onCancelDelete: () => cancelled = true,
            onConfirmDelete: () {},
          ),
        ),
      ),
    );

    await tester.tap(find.text(AppCopy.lineup.cancelDelete));
    await tester.pump();
    expect(cancelled, isTrue);
  });

  testWidgets('Supprimer appelle onConfirmDelete', (tester) async {
    var confirmed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MatchLineupListTile(
            lineup: lineup,
            zoneAvatars: zoneAvatars,
            liberoAvatar: liberoAvatar,
            warnings: (unavailable: 0, unconfirmed: 0),
            onLoad: () {},
            onDelete: () {},
            confirmingDelete: true,
            onCancelDelete: () {},
            onConfirmDelete: () => confirmed = true,
          ),
        ),
      ),
    );

    await tester.tap(find.text(AppCopy.lineup.confirmDelete));
    await tester.pump();
    expect(confirmed, isTrue);
  });

  testWidgets('une seule annonce : libellé carte + corbeille distincte', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MatchLineupListTile(
            lineup: lineup,
            zoneAvatars: zoneAvatars,
            liberoAvatar: liberoAvatar,
            warnings: (unavailable: 1, unconfirmed: 2),
            onLoad: () {},
            onDelete: () {},
            confirmingDelete: false,
            onCancelDelete: () {},
            onConfirmDelete: () {},
          ),
        ),
      ),
    );

    final cardLabel = AppCopy.lineup.avatarsSemantics(
      name: lineup.name,
      unavailable: 1,
      unconfirmed: 2,
    );
    expect(cardLabel, 'Six de base : 1 non dispo, 2 non confirmés');
    expect(find.bySemanticsLabel(cardLabel), findsOneWidget);
    // Un seul nœud contient le nom (carte) ; la corbeille reste distincte.
    expect(
      find.bySemanticsLabel(RegExp(RegExp.escape(lineup.name))),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(AppCopy.lineup.deleteTooltip),
      findsOneWidget,
    );
    handle.dispose();
  });
}
