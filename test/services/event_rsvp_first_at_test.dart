import 'package:cloud_firestore/cloud_firestore.dart';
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

    test('jamais rsvpFirstAt avec none ; une clé rsvp none compte comme réponse',
        () {
      final none = EventRsvpOperations.rsvpDirectPatch(
        uid: 'uidA',
        status: RsvpStatus.none,
        event: event(),
      );
      expect(none.keys, isNot(contains('rsvpFirstAt.uidA')));
      final afterNone = EventRsvpOperations.rsvpDirectPatch(
        uid: 'uidA',
        status: RsvpStatus.yes,
        event: event(rsvp: {'uidA': 'none'}),
      );
      expect(afterNone.keys, isNot(contains('rsvpFirstAt.uidA')));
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

  group('EventRsvpOperations.updateWithFirstAtFallback', () {
    final patch = <String, Object>{
      'rsvp.uidA': 'yes',
      'rsvpFirstAt.uidA': 'ts',
    };

    test('retente sans rsvpFirstAt sur permission-denied', () async {
      final writes = <Map<String, Object>>[];
      await EventRsvpOperations.updateWithFirstAtFallback(
        patch,
        uid: 'uidA',
        write: (data) async {
          writes.add(data);
          if (writes.length == 1) {
            throw FirebaseException(
              plugin: 'cloud_firestore',
              code: 'permission-denied',
            );
          }
        },
      );
      expect(writes, hasLength(2));
      expect(writes[1].keys, isNot(contains('rsvpFirstAt.uidA')));
      expect(writes[1]['rsvp.uidA'], 'yes');
    });

    test('ne retente pas une autre erreur', () async {
      var calls = 0;
      await expectLater(
        EventRsvpOperations.updateWithFirstAtFallback(
          patch,
          uid: 'uidA',
          write: (data) async {
            calls++;
            throw FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');
          },
        ),
        throwsA(isA<FirebaseException>()),
      );
      expect(calls, 1);
    });
  });
}
