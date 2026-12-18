import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/utils/locker_headliners.dart';
import 'package:viro_team_v2/features/club/utils/locker_view.dart';
import 'package:viro_team_v2/features/club/widgets/club_headliners_section.dart';
import 'package:viro_team_v2/features/club/widgets/club_season_section.dart';
import 'package:viro_team_v2/features/club/widgets/locker_headliner_avatar.dart';
import 'package:viro_team_v2/widgets/lists/club_season_summary_list_tile.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    MaterialApp(theme: ViroTheme.light, home: Scaffold(body: child)),
  );
  await tester.pumpAndSettle();
}

LockerHeadliner _headliner(String id, LockerTrophyKey key) => LockerHeadliner(
      key: key,
      row: LockerRow(id: id, name: 'Joueur $id', value: 1, isMe: false, rank: 1),
      isTeam: false,
    );

void main() {
  final copy = AppCopy.clubLocker;

  testWidgets('têtes d\'affiche : un avatar chacune, tap et « Tout voir »', (
    tester,
  ) async {
    LockerHeadliner? opened;
    var seeAll = false;
    final first = _headliner('a', LockerTrophyKey.presence);
    await _pump(
      tester,
      ClubHeadlinersSection(
        headliners: [first, _headliner('b', LockerTrophyKey.streak)],
        play: false,
        onOpen: (headliner) => opened = headliner,
        onSeeAll: () => seeAll = true,
      ),
    );
    expect(find.text(copy.headlinersTitle), findsOneWidget);
    expect(find.byType(LockerHeadlinerAvatar), findsNWidgets(2));
    await tester.tap(find.byType(LockerHeadlinerAvatar).first);
    expect(opened, same(first));
    await tester.tap(find.text(copy.seeAll));
    expect(seeAll, isTrue);
  });

  testWidgets('quatre têtes d\'affiche sur 320 pt : pas de débordement', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pump(
      tester,
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: ClubHeadlinersSection(
          headliners: [
            _headliner('a', LockerTrophyKey.presence),
            _headliner('b', LockerTrophyKey.streak),
            _headliner('c', LockerTrophyKey.quickest),
            _headliner('d', LockerTrophyKey.absences),
          ],
          play: false,
          onOpen: (_) {},
          onSeeAll: () {},
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(LockerHeadlinerAvatar), findsNWidgets(4));
  });

  testWidgets('tous les trophées : carrousel qui se fait glisser', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final keys = [
      LockerTrophyKey.presence,
      LockerTrophyKey.streak,
      LockerTrophyKey.quickest,
      LockerTrophyKey.convocations,
      LockerTrophyKey.starts,
      LockerTrophyKey.absences,
    ];
    await _pump(
      tester,
      ClubHeadlinersSection(
        headliners: [
          for (final (i, key) in keys.indexed) _headliner('p$i', key),
        ],
        play: false,
        onOpen: (_) {},
        onSeeAll: () {},
      ),
    );
    expect(tester.takeException(), isNull);
    final names = find.text('Joueur');
    expect(names, findsNWidgets(keys.length));
    final lastAvatar = find.byType(LockerHeadlinerAvatar).last;
    expect(tester.getTopLeft(lastAvatar).dx, greaterThan(375));
    await tester.drag(find.byType(SingleChildScrollView), const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(tester.getTopRight(lastAvatar).dx, lessThanOrEqualTo(375));
  });

  testWidgets('têtes d\'affiche : aucune → ligne d\'attente', (tester) async {
    await _pump(
      tester,
      ClubHeadlinersSection(
        headliners: const [],
        play: false,
        onOpen: (_) {},
        onSeeAll: () {},
      ),
    );
    expect(find.byType(LockerHeadlinerAvatar), findsNothing);
    expect(
      find.text(copy.notEnoughSessions(lockerMinConvocations)),
      findsOneWidget,
    );
  });

  testWidgets('ta saison : présence et série, lien « Détail »', (tester) async {
    var opened = false;
    await _pump(
      tester,
      ClubSeasonSection(
        title: copy.seasonTitle,
        presencePercent: 92,
        presenceRank: 4,
        streak: 6,
        bestStreak: 9,
        onOpenDetail: () => opened = true,
      ),
    );
    expect(find.byType(ClubSeasonSummaryListTile), findsNWidgets(2));
    expect(find.text(copy.seasonPresenceTitle(92)), findsOneWidget);
    expect(find.text(copy.seasonPresenceDetail(4)), findsOneWidget);
    expect(find.text(copy.seasonStreakTitle(6)), findsOneWidget);
    await tester.tap(find.text(copy.seasonDetail));
    expect(opened, isTrue);
  });
}
