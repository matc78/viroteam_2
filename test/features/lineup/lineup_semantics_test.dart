import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_bench_player_tile.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_court.dart';
import 'package:viro_team_v2/models/match_lineup.dart';
import 'package:viro_team_v2/services/lineup/lineup_logic.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(
        theme: ViroTheme.light,
        home: Scaffold(body: child),
      );

  testWidgets('zone vide annoncée via Semantics', (tester) async {
    await tester.pumpWidget(
      wrap(
        SingleChildScrollView(
          child: LineupCourt(
            slots: LineupSlots.empty,
            players: const {},
            selectedId: null,
            onTapSpot: (_) {},
            onTapPlayer: (_) {},
            onDrop: (_, _) {},
          ),
        ),
      ),
    );

    expect(
      find.bySemanticsLabel(AppCopy.lineup.zoneSpotSemantics(zone: 4)),
      findsOneWidget,
    );
  });

  testWidgets('tuile banc : label Prénom Nom, statut', (tester) async {
    await tester.pumpWidget(
      wrap(
        LineupBenchPlayerTile(
          memberId: 'a',
          initials: 'JD',
          fullName: 'Jean Dupont',
          status: LineupPlayerStatus.maybe,
          selected: false,
          onTap: () {},
        ),
      ),
    );

    final label = AppCopy.lineup.benchPlayerSemantics(
      fullName: 'Jean Dupont',
      statusLabel: AppCopy.lineup.statusMaybe,
    );
    expect(find.bySemanticsLabel(label), findsOneWidget);
  });
}
