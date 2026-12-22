import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/planning/widgets/planning_event_tile.dart';
import 'package:viro_team_v2/features/planning/widgets/planning_rsvp_badge.dart';
import 'package:viro_team_v2/models/club_event.dart';

Future<void> _pump(WidgetTester tester, {required bool canceled}) =>
    tester.pumpWidget(
      MaterialApp(
        theme: ViroTheme.light,
        home: Scaffold(
          body: PlanningEventTile(
            event: ClubEvent(
              id: 'e1',
              clubId: 'c1',
              type: 'training',
              title: 'Entraînement',
              date: DateTime(2026, 12, 23),
              canceled: canceled,
            ),
          ),
        ),
      ),
    );

void main() {
  testWidgets('annulé : marqué « Annulé », sans réponses', (tester) async {
    await _pump(tester, canceled: true);
    expect(find.text(AppCopy.planning.canceledBadge), findsOneWidget);
    expect(find.byType(PlanningRsvpSummaryRow), findsNothing);
  });

  testWidgets('maintenu : pas de marque, réponses affichées', (tester) async {
    await _pump(tester, canceled: false);
    expect(find.text(AppCopy.planning.canceledBadge), findsNothing);
    expect(find.byType(PlanningRsvpSummaryRow), findsOneWidget);
  });
}
