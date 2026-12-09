import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_player_chip.dart';
import 'package:viro_team_v2/services/lineup/lineup_logic.dart';
import 'package:viro_team_v2/widgets/common/viro_status_badge.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(
        theme: ViroTheme.light,
        home: Scaffold(body: Center(child: child)),
      );

  testWidgets('peut-être → point orange (warning)', (tester) async {
    await tester.pumpWidget(
      wrap(
        const LineupPlayerChip(
          initials: 'AM',
          status: LineupPlayerStatus.maybe,
          firstName: 'Alex',
        ),
      ),
    );

    final dot = tester.widget<Container>(
      find.byKey(LineupPlayerChip.rsvpDotKey(LineupPlayerStatus.maybe)),
    );
    final decoration = dot.decoration! as BoxDecoration;
    expect(decoration.color, ViroColors.warning);
    expect(find.text(AppCopy.lineup.absentBadge), findsNothing);
  });

  testWidgets('sans réponse → point gris (textMuted / neutral)', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        const LineupPlayerChip(
          initials: 'BN',
          status: LineupPlayerStatus.unanswered,
        ),
      ),
    );

    expect(
      find.byKey(LineupPlayerChip.rsvpDotKey(LineupPlayerStatus.unanswered)),
      findsOneWidget,
    );
    expect(
      find.byKey(LineupPlayerChip.rsvpDotKey(LineupPlayerStatus.maybe)),
      findsNothing,
    );
  });

  testWidgets('absent → badge rouge, pas de point RSVP', (tester) async {
    await tester.pumpWidget(
      wrap(
        const LineupPlayerChip(
          initials: 'CD',
          status: LineupPlayerStatus.absent,
        ),
      ),
    );

    expect(find.text(AppCopy.lineup.absentBadge), findsOneWidget);
    expect(find.byType(ViroStatusBadge), findsOneWidget);
    expect(
      find.byKey(LineupPlayerChip.rsvpDotKey(LineupPlayerStatus.maybe)),
      findsNothing,
    );
    expect(
      find.byKey(LineupPlayerChip.rsvpDotKey(LineupPlayerStatus.unanswered)),
      findsNothing,
    );
  });
}
