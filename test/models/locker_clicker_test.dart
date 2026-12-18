import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/models/locker_clicker.dart';
import 'package:viro_team_v2/utils/paris_time.dart';

void main() {
  group('LockerClickerRecords.fromMap', () {
    test('null si document absent, vide si champs manquants', () {
      expect(LockerClickerRecords.fromMap(null), isNull);
      final records = LockerClickerRecords.fromMap({})!;
      expect(records.seasonKey, isNull);
      expect(records.entries, isEmpty);
    });

    test('trie par record, rang compétition, ignore les records nuls', () {
      final at = Timestamp.fromDate(DateTime.utc(2026, 12, 14));
      final records = LockerClickerRecords.fromMap({
        'seasonKey': '2027-06-30',
        'entries': {
          'p1': {'best': 80, 'at': at, 'name': 'Léa', 'photoUrl': null},
          'p2': {'best': 95, 'at': at, 'name': 'Tom', 'photoUrl': 'u'},
          'p3': {'best': 80, 'name': 'Anna'},
          'p4': {'best': 0, 'name': 'Zéro'},
          'p5': 'pas une entrée',
        },
      })!;
      expect(records.entries.map((entry) => entry.memberId), [
        'p2',
        'p3',
        'p1',
      ]);
      expect(records.entries.map((entry) => entry.rank), [1, 2, 2]);
      expect(records.entries.first.person.photoUrl, 'u');
      expect(records.entries.last.at, isNotNull);
      expect(records.entries[1].at, isNull);
      expect(records.entriesForSeason('2027-06-30'), hasLength(3));
      expect(records.entriesForSeason('none'), isEmpty);
    });
  });

  group('LockerClickerState.fromMap', () {
    test('null si jamais joué, valeurs par défaut sinon', () {
      expect(LockerClickerState.fromMap(null), isNull);
      final state = LockerClickerState.fromMap({})!;
      expect(state.lastWeek, isNull);
      expect(state.best, 0);
      expect(state.gameSubmitted, isFalse);
      expect(state.plays, 0);
    });

    test('partie de la semaine et record de saison', () {
      final state = LockerClickerState.fromMap({
        'lastWeek': '2026-W51',
        'gameId': 'g1',
        'gameSubmitted': true,
        'best': 88,
        'seasonKey': 'none',
        'plays': 3,
      })!;
      // Mercredi 16 décembre 2026 : semaine 51.
      expect(state.playedThisWeek(DateTime.utc(2026, 12, 16, 12)), isTrue);
      // Lundi 21 décembre, 0 h 30 à Paris : nouvelle semaine.
      expect(state.playedThisWeek(DateTime.utc(2026, 12, 20, 23, 30)), isFalse);
      expect(state.bestForSeason('none'), 88);
      expect(state.bestForSeason('2027-06-30'), 0);
      expect(state.gameSubmitted, isTrue);
      expect(state.plays, 3);
    });
  });

  test('LockerClickerSubmitResult.fromMap', () {
    final result = LockerClickerSubmitResult.fromMap({
      'accepted': true,
      'best': 91,
      'rank': 2,
    });
    expect(result.accepted, isTrue);
    expect(result.best, 91);
    expect(result.rank, 2);
    final refused = LockerClickerSubmitResult.fromMap({
      'accepted': false,
      'best': 0,
      'rank': null,
    });
    expect(refused.accepted, isFalse);
    expect(refused.rank, isNull);
  });

  test('LockerClickerRefusal.fromCode', () {
    expect(
      LockerClickerRefusal.fromCode('already_played'),
      LockerClickerRefusal.alreadyPlayed,
    );
    expect(LockerClickerRefusal.fromCode('autre'), isNull);
  });

  group('semaine ISO et saison (Paris)', () {
    test('la semaine change le lundi à 0 h Paris', () {
      // Dimanche 20 décembre 23 h 59 à Paris = 22 h 59 UTC.
      expect(parisIsoWeekKey(DateTime.utc(2026, 12, 20, 22, 59)), '2026-W51');
      expect(parisIsoWeekKey(DateTime.utc(2026, 12, 20, 23)), '2026-W52');
    });

    test('le 31 décembre peut appartenir à la semaine 1', () {
      // Jeudi 31 décembre 2026 : semaine 53 de 2026 ; 1er janvier 2026 = W01.
      expect(parisIsoWeekKey(DateTime.utc(2026, 12, 31, 12)), '2026-W53');
      expect(parisIsoWeekKey(DateTime.utc(2025, 12, 31, 12)), '2026-W01');
    });

    test('clé de saison = date Paris de la fin de saison, ou none', () {
      expect(lockerClickerSeasonKey(null), 'none');
      expect(
        lockerClickerSeasonKey(DateTime.utc(2027, 6, 30, 22, 30)),
        '2027-07-01',
      );
    });
  });
}
