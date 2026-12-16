import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/services/event/event_rsvp_operations.dart';

void main() {
  ClubEvent event({
    Map<String, DateTime> rsvpFirstAt = const {},
    Map<String, String> rsvp = const {},
  }) =>
      ClubEvent(
        id: 'e1',
        clubId: 'c1',
        type: 'training',
        title: 'Entraînement',
        date: DateTime(2026, 10, 12),
        rsvpFirstAt: rsvpFirstAt,
        rsvp: rsvp,
      );

  group('EventRsvpOperations.rsvpDirectPatch', () {
    test('écrit rsvpFirstAt à la première réponse', () {
      final patch = EventRsvpOperations.rsvpDirectPatch(
        uid: 'uidA',
        status: RsvpStatus.yes,
        event: event(),
      );
      expect(patch.keys, contains('rsvpFirstAt.uidA'));
      expect(patch.keys, contains('rsvpUpdatedAt.uidA'));
    });

    test('ne réécrit pas rsvpFirstAt à la deuxième réponse', () {
      final patch = EventRsvpOperations.rsvpDirectPatch(
        uid: 'uidA',
        status: RsvpStatus.no,
        event: event(rsvpFirstAt: {'uidA': DateTime(2026, 10, 12, 9)}),
      );
      expect(patch.keys, isNot(contains('rsvpFirstAt.uidA')));
      expect(patch['rsvp.uidA'], 'no');
    });

    test('réponse antérieure sans rsvpFirstAt : pas de première réponse inventée',
        () {
      final patch = EventRsvpOperations.rsvpDirectPatch(
        uid: 'uidA',
        status: RsvpStatus.no,
        event: event(rsvp: {'uidA': 'yes'}),
      );
      expect(patch.keys, isNot(contains('rsvpFirstAt.uidA')));
      expect(patch.keys, contains('rsvpUpdatedAt.uidA'));
    });
  });
}
