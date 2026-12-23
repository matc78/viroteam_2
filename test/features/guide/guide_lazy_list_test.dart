import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/features/planning/widgets/club_planning_day_states.dart';
import 'package:viro_team_v2/models/club_event.dart';

ClubEvent _event(int index, {bool isGuideExample = false}) => ClubEvent(
  id: 'e$index',
  clubId: 'c1',
  type: EventTypes.training,
  title: 'e$index',
  date: DateTime(2026, 12, 24),
  isGuideExample: isGuideExample,
);

Future<void> _pump(WidgetTester tester, List<ClubEvent> events) =>
    tester.pumpWidget(
      MaterialApp(
        theme: ViroTheme.light,
        home: Scaffold(
          body: ClubPlanningDayList(
            events: events,
            eventTileBuilder: (event) =>
                SizedBox(height: 120, child: Text(event.title)),
          ),
        ),
      ),
    );

void main() {
  testWidgets('jour chargé : l\'exemple du guide est construit sous le pli', (
    tester,
  ) async {
    final last = find.text('e29', skipOffstage: false);
    await _pump(tester, [for (var i = 0; i < 30; i++) _event(i)]);
    expect(last, findsNothing);
    await _pump(tester, [
      for (var i = 0; i < 29; i++) _event(i),
      _event(29, isGuideExample: true),
    ]);
    expect(last, findsOneWidget);
  });
}
