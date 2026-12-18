import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/features/club/utils/locker_update_schedule.dart';

void main() {
  group('nextLockerUpdate', () {
    test('avant 4h : aujourd’hui à 4h', () {
      expect(
        nextLockerUpdate(DateTime(2026, 12, 18, 2, 30)),
        DateTime(2026, 12, 18, 4),
      );
    });

    test('4h passé : demain à 4h', () {
      expect(
        nextLockerUpdate(DateTime(2026, 12, 18, 4)),
        DateTime(2026, 12, 19, 4),
      );
      expect(
        nextLockerUpdate(DateTime(2026, 12, 18, 21)),
        DateTime(2026, 12, 19, 4),
      );
    });

    test('fin de mois : passe au mois suivant', () {
      expect(
        nextLockerUpdate(DateTime(2026, 12, 31, 12)),
        DateTime(2027, 1, 1, 4),
      );
    });
  });
}
