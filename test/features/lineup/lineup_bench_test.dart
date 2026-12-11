import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_bench.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/match_lineup.dart';

ClubEvent _event(List<String> convoked) => ClubEvent(
  id: 'event1',
  clubId: 'club1',
  type: EventTypes.match,
  title: 'Match',
  date: DateTime(2026, 12, 9),
  teamIds: const ['team1'],
  teamMemberIds: convoked,
);

Widget _bench(ClubEvent event, LineupSlots slots) => MaterialApp(
  theme: ViroTheme.light,
  home: Scaffold(
    body: SingleChildScrollView(
      child: LineupBench(
        event: event,
        slots: slots,
        players: const {},
        selectedId: null,
        onTapPlayer: (_) {},
        onDropToBench: (_) {},
      ),
    ),
  ),
);

void main() {
  testWidgets('aucun convoqué : état vide « personne n’est convoqué »', (
    tester,
  ) async {
    await tester.pumpWidget(_bench(_event(const []), LineupSlots.empty));

    expect(find.text(AppCopy.lineup.benchEmpty), findsOneWidget);
    expect(find.text(AppCopy.lineup.benchAllPlaced), findsNothing);
  });

  testWidgets('tous les convoqués placés : banc « tout le monde joue »', (
    tester,
  ) async {
    final slots = LineupSlots.empty.copyWith(zones: {1: 'a', 2: 'b'});
    await tester.pumpWidget(_bench(_event(const ['a', 'b']), slots));

    expect(find.text(AppCopy.lineup.benchAllPlaced), findsOneWidget);
    expect(find.text(AppCopy.lineup.benchEmpty), findsNothing);
  });

  testWidgets('« Au banc » seulement quand un titulaire est sélectionné', (
    tester,
  ) async {
    final slots = LineupSlots.empty.copyWith(zones: {1: 'a'});
    var benched = 0;
    Widget bench(String? selectedId) => MaterialApp(
      theme: ViroTheme.light,
      home: Scaffold(
        body: LineupBench(
          event: _event(const ['a', 'b']),
          slots: slots,
          players: const {},
          selectedId: selectedId,
          onTapPlayer: (_) {},
          onDropToBench: (_) {},
          onBenchSelected: () => benched++,
        ),
      ),
    );
    final action = find.text(AppCopy.lineup.benchSelectedAction);

    await tester.pumpWidget(bench(null));
    expect(action, findsNothing);

    await tester.pumpWidget(bench('b'));
    expect(action, findsNothing, reason: 'remplaçant sélectionné');

    await tester.pumpWidget(bench('a'));
    await tester.tap(action);
    expect(benched, 1);
  });
}
