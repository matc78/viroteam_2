import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_court.dart';
import 'package:viro_team_v2/models/match_lineup.dart';
import 'package:viro_team_v2/services/lineup/lineup_logic.dart';

LineupCourtPlayer _player(String initials, String firstName) =>
    LineupCourtPlayer(
      initials: initials,
      firstName: firstName,
      fullName: firstName,
      status: LineupPlayerStatus.present,
    );

void main() {
  testWidgets('glisser un titulaire sur une autre case, sans appui long', (
    tester,
  ) async {
    (String, LineupSpot)? dropped;
    await tester.pumpWidget(
      MaterialApp(
        theme: ViroTheme.light,
        home: Scaffold(
          body: LineupCourt(
            slots: const LineupSlots(zones: {4: 'a', 3: 'b'}),
            players: {'a': _player('AA', 'Ana'), 'b': _player('BB', 'Ben')},
            selectedId: null,
            onTapSpot: (_) {},
            onTapPlayer: (_) {},
            onDrop: (memberId, spot) => dropped = (memberId, spot),
          ),
        ),
      ),
    );

    final from = tester.getCenter(find.text('AA'));
    final to = tester.getCenter(find.text('BB'));
    final gesture = await tester.startGesture(from);
    await tester.pump();
    await gesture.moveTo(Offset.lerp(from, to, 0.5)!);
    await tester.pump();
    await gesture.moveTo(to);
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(dropped?.$1, 'a');
    expect(dropped?.$2, isA<ZoneSpot>().having((s) => s.zone, 'zone', 3));
  });
}
