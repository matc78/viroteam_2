import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/features/lineup/providers/match_lineup_providers.dart';
import 'package:viro_team_v2/features/lineup/screens/match_lineup_screen.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_bench.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_court.dart';
import 'package:viro_team_v2/features/training/providers/training_providers.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/match_lineup.dart';
import 'package:viro_team_v2/services/lineup/lineup_formations.dart';
import 'package:viro_team_v2/widgets/common/viro_filter_chip.dart';

/// Écran de compo à trois coachs : moi (rien soumis), Julie (soumise, avec
/// date), Karim (rien soumis).
Widget _screen({required List<MatchLineupCoachTab> tabs}) {
  final event = ClubEvent(
    id: 'e1',
    clubId: 'c1',
    type: EventTypes.match,
    title: 'Test compo',
    date: DateTime(2026, 12, 21),
    teamIds: const ['t1'],
    teamMemberIds: const ['a', 'b'],
  );
  return ProviderScope(
    overrides: [
      trainingAuthUidProvider.overrideWithValue('me'),
      matchLineupEventProvider.overrideWith(
        (ref, target) => Stream.value(event),
      ),
      matchLineupProposalsProvider.overrideWith(
        (ref, args) => Stream.value([
          for (final tab in tabs)
            if (tab.proposal != null) tab.proposal!,
        ]),
      ),
      matchLineupCoachTabsProvider.overrideWith((ref, args) => tabs),
      matchLineupSportProvider.overrideWith(
        (ref, clubId) => const AsyncValue.data(LineupSport.volleyball),
      ),
      matchLineupViewProvider.overrideWith(
        (ref, args) => const MatchLineupView(
          courtPlayers: <String, LineupCourtPlayer>{},
          benchPlayers: <String, LineupBenchPlayer>{},
          savedCount: 0,
        ),
      ),
    ],
    child: MaterialApp.router(
      theme: ViroTheme.light,
      routerConfig: GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) =>
                const MatchLineupScreen(clubId: 'c1', eventId: 'e1'),
          ),
        ],
      ),
    ),
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr_FR');
    await initializeDateFormatting('fr');
  });

  final tabs = [
    const MatchLineupCoachTab(
      coachUid: 'me',
      label: 'Toi',
      isMe: true,
      proposal: null,
    ),
    MatchLineupCoachTab(
      coachUid: 'julie',
      label: 'Julie',
      isMe: false,
      proposal: MatchLineup(
        coachUid: 'julie',
        slots: const LineupSlots(zones: {4: 'a'}),
        submittedAt: DateTime(2026, 12, 11, 12, 16),
      ),
    ),
    const MatchLineupCoachTab(
      coachUid: 'karim',
      label: 'Karim',
      isMe: false,
      proposal: null,
    ),
  ];

  testWidgets(
    'les onglets restent à la même place et centrés, quel que soit l’onglet',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_screen(tabs: tabs));
      await tester.pumpAndSettle();

      final chips = find.byType(ViroFilterChip);
      Rect bounds() => tester
          .getRect(chips.first)
          .expandToInclude(tester.getRect(chips.last));

      final onMine = bounds();
      expect(
        (onMine.center.dx - 390 / 2).abs(),
        lessThan(1),
        reason: 'onglets centrés',
      );

      for (final index in [1, 2, 0]) {
        await tester.tap(chips.at(index));
        await tester.pumpAndSettle();
        expect(bounds(), onMine, reason: 'onglet $index');
      }
    },
  );
}
