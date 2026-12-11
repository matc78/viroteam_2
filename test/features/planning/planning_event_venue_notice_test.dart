import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/features/planning/utils/planning_event_display.dart';
import 'package:viro_team_v2/models/club_event.dart';

ClubEvent _match({String? source, String? location}) {
  return ClubEvent(
    id: 'e1',
    clubId: 'c1',
    type: EventTypes.match,
    title: 'Match',
    date: DateTime(2026, 12, 10),
    source: source,
    location: location,
  );
}

void main() {
  group('PlanningEventDisplay.needsVenueNotice', () {
    test('source ffr sans lieu → vrai', () {
      expect(
        PlanningEventDisplay.needsVenueNotice(_match(source: 'ffr')),
        isTrue,
      );
    });

    test('source ffr avec lieu → faux', () {
      expect(
        PlanningEventDisplay.needsVenueNotice(
          _match(source: 'ffr', location: 'Stade'),
        ),
        isFalse,
      );
    });

    test('source ffhb sans lieu → faux', () {
      expect(
        PlanningEventDisplay.needsVenueNotice(_match(source: 'ffhb')),
        isFalse,
      );
    });

    test('source null → faux', () {
      expect(PlanningEventDisplay.needsVenueNotice(_match()), isFalse);
    });
  });
}
