import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/models/locker_stats.dart';

void main() {
  group('TeamLockerStats.fromMap', () {
    test('null si document absent', () {
      expect(TeamLockerStats.fromMap(null), isNull);
      expect(TeamLockerStaffStats.fromMap(null), isNull);
      expect(ClubLockerStats.fromMap(null), isNull);
    });

    test('champs manquants : listes vides', () {
      final stats = TeamLockerStats.fromMap({'teamId': 't1'})!;
      expect(stats.teamId, 't1');
      expect(stats.players, isEmpty);
      expect(stats.presence, isEmpty);
      expect(stats.convocations, isEmpty);
      expect(stats.streak, isEmpty);
      expect(stats.computedAt, isNull);
      expect(TeamLockerStaffStats.fromMap({})!.starts, isEmpty);
      expect(ClubLockerStats.fromMap({})!.tribe, isEmpty);
    });

    test('absences absentes : null (trophées piquants coupés)', () {
      final stats = TeamLockerStats.fromMap({
        'trophies': {'presence': <dynamic>[]},
        'players': {
          'p1': {
            'name': 'Léa',
            'photoUrl': null,
            'convoked': 4,
            'yes': 3,
            'streak': 2,
            'bestStreak': 3,
          },
        },
      })!;
      expect(stats.absences, isNull);
      expect(stats.players['p1']!.absences, isNull);
      expect(stats.players['p1']!.person.name, 'Léa');
    });

    test('lit classements, joueurs et dates', () {
      final at = Timestamp.fromDate(DateTime.utc(2026, 12, 15));
      final stats = TeamLockerStats.fromMap({
        'teamId': 't1',
        'windowStart': at,
        'computedAt': at,
        'trophies': {
          'presence': [
            {'memberId': 'p1', 'value': 90, 'rank': 1},
            {'memberId': 'p2', 'value': 50, 'rank': null},
          ],
          'absences': [
            {'memberId': 'p2', 'value': 2, 'rank': 1},
          ],
        },
        'players': {
          'p1': {'name': 'Léa', 'convoked': 4, 'yes': 3, 'absences': 1},
        },
      })!;
      expect(
        stats.computedAt!.isAtSameMomentAs(DateTime.utc(2026, 12, 15)),
        isTrue,
      );
      expect(stats.presence.first.rank, 1);
      expect(stats.presence.last.rank, isNull);
      expect(stats.absences!.single.memberId, 'p2');
      expect(stats.players['p1']!.absences, 1);
      expect(stats.players['p1']!.convoked, 4);
    });
  });

  group('ClubLockerStats.fromMap', () {
    test('lit équipes, personnes et classements', () {
      final stats = ClubLockerStats.fromMap({
        'teams': {
          't1': {'name': 'Seniors'},
        },
        'people': {
          'p1': {'name': 'Léa', 'photoUrl': 'u', 'teamName': 'Seniors'},
        },
        'trophies': {
          'teamPresence': [
            {'memberId': 't1', 'value': 80, 'rank': 1},
          ],
          'pillar': [
            {'memberId': 'p1', 'value': 9, 'rank': 1},
          ],
        },
      })!;
      expect(stats.teamNames['t1'], 'Seniors');
      expect(stats.people['p1']!.teamName, 'Seniors');
      expect(stats.people['p1']!.person.photoUrl, 'u');
      expect(stats.teamPresence.single.memberId, 't1');
      expect(stats.pillar.single.value, 9);
      expect(stats.teamAbsence, isEmpty);
    });
  });
}
