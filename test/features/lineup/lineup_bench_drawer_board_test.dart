import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_bench.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_bench_drawer_board.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_court.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/match_lineup.dart';
import 'package:viro_team_v2/services/lineup/lineup_formations.dart';
import 'package:viro_team_v2/services/lineup/lineup_logic.dart';

final _event = ClubEvent(
  id: 'e1',
  clubId: 'c1',
  type: EventTypes.match,
  title: 'Match',
  date: DateTime(2026, 12, 20),
  teamIds: const ['t1'],
  teamMemberIds: const ['alex', 'bruno', 'chloe'],
  rsvp: const {'alex': 'yes', 'bruno': 'yes', 'chloe': 'yes'},
);

const _names = {'alex': 'Alex', 'bruno': 'Bruno', 'chloe': 'Chloé'};

/// Plateau de compo avec un état local minimal (placement via
/// [placePlayer]) pour exercer l'ouverture / la fermeture du tiroir.
class _Harness extends StatefulWidget {
  const _Harness({this.initial = LineupSlots.empty});

  final LineupSlots initial;

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  late LineupSlots slots = widget.initial;
  String? selectedId;

  void _place(String memberId, LineupSpot spot) => setState(() {
    slots = placePlayer(slots, memberId, spot);
    selectedId = null;
  });

  void _tapPlayer(String memberId) => setState(() {
    if (selectedId == memberId) {
      selectedId = null;
      return;
    }
    final tapped = lineupSpotOf(slots, memberId);
    final selected = selectedId;
    if (selected != null && tapped != null) {
      slots = placePlayer(slots, selected, tapped);
      selectedId = null;
      return;
    }
    selectedId = memberId;
  });

  @override
  Widget build(BuildContext context) {
    return LineupBenchDrawerBoard(
      event: _event,
      formation: resolveLineupFormation(LineupSport.football, null)!,
      slots: slots,
      courtPlayers: {
        for (final entry in _names.entries)
          entry.key: LineupCourtPlayer(
            initials: entry.value[0],
            firstName: entry.value,
            fullName: entry.value,
            status: LineupPlayerStatus.present,
          ),
      },
      benchPlayers: {
        for (final entry in _names.entries)
          entry.key: LineupBenchPlayer(
            memberId: entry.key,
            initials: entry.value[0],
            firstName: entry.value,
            lastName: '',
            fullName: entry.value,
            status: LineupPlayerStatus.present,
          ),
      },
      selectedId: selectedId,
      onTapSpot: (spot) {
        final selected = selectedId;
        if (selected != null) _place(selected, spot);
      },
      onTapPlayer: _tapPlayer,
      onDrop: _place,
      onBenchSelected: () {},
      onSwapWithStarter: (benchId, starterId) =>
          _place(benchId, lineupSpotOf(slots, starterId)!),
    );
  }
}

Widget _app(Widget child) => MaterialApp(
  theme: ViroTheme.light,
  home: Scaffold(body: SizedBox(width: 400, height: 700, child: child)),
);

Offset _drawerOffset(WidgetTester tester) => tester
    .widget<AnimatedSlide>(find.byKey(LineupBenchDrawerBoard.drawerKey))
    .offset;

void main() {
  testWidgets('le bouton Banc ouvre le tiroir des remplaçants', (tester) async {
    await tester.pumpWidget(_app(const _Harness()));
    expect(_drawerOffset(tester), isNot(Offset.zero));

    await tester.tap(find.text(AppCopy.lineup.benchToggleLabel));
    await tester.pumpAndSettle();
    expect(_drawerOffset(tester), Offset.zero);
    expect(find.text('Alex'), findsWidgets);
  });

  testWidgets('choisir un remplaçant referme le tiroir, un poste le place', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const _Harness()));
    await tester.tap(find.text(AppCopy.lineup.benchToggleLabel));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bruno'));
    await tester.pumpAndSettle();
    expect(_drawerOffset(tester), isNot(Offset.zero));
    expect(find.text(AppCopy.lineup.placeHint('Bruno')), findsOneWidget);

    // Case 10 = buteur du 4-3-3.
    await tester.tap(find.byKey(const ValueKey('lineup-pitch-slot-10')));
    await tester.pumpAndSettle();
    final state = tester.state<_HarnessState>(find.byType(_Harness));
    expect(state.slots.zones, {10: 'bruno'});
    expect(find.text(AppCopy.lineup.placeHint('Bruno')), findsNothing);
  });

  testWidgets('glisser un titulaire sur Banc ouvre le tiroir ; le déposer sur '
      'un remplaçant les échange', (tester) async {
    await tester.pumpWidget(
      _app(const _Harness(initial: LineupSlots(zones: {10: 'alex'}))),
    );

    final starter = find.descendant(
      of: find.byKey(const ValueKey('lineup-pitch-slot-10')),
      matching: find.text('Alex'),
    );
    final gesture = await tester.startGesture(tester.getCenter(starter));
    await tester.pump(const Duration(milliseconds: 600));
    await gesture.moveTo(
      tester.getCenter(find.text(AppCopy.lineup.benchToggleLabel)),
    );
    await tester.pump();
    await tester.pumpAndSettle();
    expect(_drawerOffset(tester), Offset.zero);

    final chloe = find.descendant(
      of: find.byType(LineupBench),
      matching: find.text('Chloé'),
    );
    await gesture.moveTo(tester.getCenter(chloe));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    final state = tester.state<_HarnessState>(find.byType(_Harness));
    expect(state.slots.zones, {10: 'chloe'});
    // Placement fait : le tiroir se referme.
    expect(_drawerOffset(tester), isNot(Offset.zero));
  });
}
