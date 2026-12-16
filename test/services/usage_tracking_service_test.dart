import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/services/usage/usage_session_tracker.dart';
import 'package:viro_team_v2/services/usage/usage_tracking_service.dart';
import 'package:viro_team_v2/utils/paris_time.dart';

/// Stockage en mémoire : compteurs initiaux + écritures reçues.
class _FakeUsageDayStore implements UsageDayStore {
  _FakeUsageDayStore([Map<String, UsageDayCounts>? initial])
    : days = {...?initial};

  final Map<String, UsageDayCounts> days;
  final List<({String uid, String dayId, UsageDayCounts delta})> writes = [];

  @override
  Future<UsageDayCounts> read(String uid, String dayId) async =>
      days[dayId] ?? const UsageDayCounts();

  @override
  void increment(String uid, String dayId, UsageDayCounts delta) {
    writes.add((uid: uid, dayId: dayId, delta: delta));
    days[dayId] = (days[dayId] ?? const UsageDayCounts()) + delta;
  }
}

void main() {
  // Mercredi 16 décembre 2026, 10 h à Paris.
  final t0 = DateTime.utc(2026, 12, 16, 9);

  group('UsageSessionTracker', () {
    test('retour après 20 s : pas d\'ouverture', () {
      final tracker = UsageSessionTracker()..start(t0, countOpen: true);
      tracker.background(t0.add(const Duration(seconds: 60)));
      tracker.foreground(t0.add(const Duration(seconds: 80)));
      tracker.background(t0.add(const Duration(seconds: 140)));
      expect(tracker.takePending(), {
        '20261216': const UsageDayCounts(seconds: 120, opens: 1),
      });
    });

    test('retour après 31 s : ouverture', () {
      final tracker = UsageSessionTracker()..start(t0, countOpen: true);
      tracker.background(t0.add(const Duration(seconds: 60)));
      tracker.foreground(t0.add(const Duration(seconds: 91)));
      tracker.background(t0.add(const Duration(seconds: 151)));
      expect(tracker.takePending(), {
        '20261216': const UsageDayCounts(seconds: 120, opens: 2),
      });
    });

    test('session de 3 h comptée 2 h', () {
      final tracker = UsageSessionTracker()..start(t0, countOpen: false);
      tracker.background(t0.add(const Duration(hours: 3)));
      expect(tracker.takePending()['20261216']!.seconds, 7200);
    });

    test('session de 3 h avec écritures périodiques : toujours 2 h', () {
      final tracker = UsageSessionTracker()..start(t0, countOpen: false);
      var total = 0;
      for (var minutes = 15; minutes <= 180; minutes += 15) {
        tracker.checkpoint(t0.add(Duration(minutes: minutes)));
        total += tracker.takePending()['20261216']?.seconds ?? 0;
      }
      tracker.background(t0.add(const Duration(hours: 3)));
      total += tracker.takePending()['20261216']?.seconds ?? 0;
      expect(total, 7200);
    });

    test('jour Paris à minuit', () {
      // Hiver : minuit à Paris = 23 h UTC la veille.
      expect(parisDayId(DateTime.utc(2026, 12, 15, 22, 59, 59)), '20261215');
      expect(parisDayId(DateTime.utc(2026, 12, 15, 23)), '20261216');
      // Été : minuit à Paris = 22 h UTC la veille.
      expect(parisDayId(DateTime.utc(2026, 7, 1, 21, 59)), '20260701');
      expect(parisDayId(DateTime.utc(2026, 7, 1, 22)), '20260702');
      // Changements d'heure 2026 : 29 mars et 25 octobre à 1 h UTC.
      expect(parisUtcOffset(DateTime.utc(2026, 3, 29, 0, 59)).inHours, 1);
      expect(parisUtcOffset(DateTime.utc(2026, 3, 29, 1)).inHours, 2);
      expect(parisUtcOffset(DateTime.utc(2026, 10, 25, 0, 59)).inHours, 2);
      expect(parisUtcOffset(DateTime.utc(2026, 10, 25, 1)).inHours, 1);

      // Une ouverture à 23 h 50 à Paris compte pour ce jour-là.
      final tracker = UsageSessionTracker()
        ..start(DateTime.utc(2026, 12, 15, 22, 50), countOpen: true);
      tracker.checkpoint(DateTime.utc(2026, 12, 15, 23, 5));
      tracker.background(DateTime.utc(2026, 12, 15, 23, 10));
      expect(tracker.takePending(), {
        '20261215': const UsageDayCounts(seconds: 900, opens: 1),
        '20261216': const UsageDayCounts(seconds: 300),
      });
    });
  });

  group('UsageTrackingService', () {
    late DateTime now;
    late _FakeUsageDayStore store;

    UsageTrackingService buildService() => UsageTrackingService(
      store: store,
      clock: () => now,
      checkpointInterval: null,
    );

    setUp(() {
      now = t0;
      store = _FakeUsageDayStore();
    });

    test('sans opt-in : aucune écriture', () async {
      final service = buildService()..updateAccount(uid: 'u1', optedIn: false);
      now = now.add(const Duration(minutes: 10));
      service.handleLifecycle(AppLifecycleState.paused);
      now = now.add(const Duration(minutes: 5));
      service.handleLifecycle(AppLifecycleState.resumed);
      now = now.add(const Duration(minutes: 10));
      service.handleLifecycle(AppLifecycleState.paused);
      await service.flush();
      expect(service.isTracking, isFalse);
      expect(store.writes, isEmpty);
    });

    test('sans compte : aucune écriture', () async {
      final service = buildService()..updateAccount(uid: null, optedIn: true);
      now = now.add(const Duration(minutes: 10));
      service.handleLifecycle(AppLifecycleState.paused);
      await service.flush();
      expect(store.writes, isEmpty);
    });

    test('avec opt-in : écrit au passage en arrière-plan', () async {
      final service = buildService()..updateAccount(uid: 'u1', optedIn: true);
      now = now.add(const Duration(minutes: 10));
      service.handleLifecycle(AppLifecycleState.inactive);
      service.handleLifecycle(AppLifecycleState.hidden);
      service.handleLifecycle(AppLifecycleState.paused);
      await service.flush();
      expect(store.writes, hasLength(1));
      expect(store.writes.single.uid, 'u1');
      expect(store.writes.single.dayId, '20261216');
      expect(
        store.writes.single.delta,
        const UsageDayCounts(seconds: 600, opens: 1),
      );
    });

    test('retrait de l\'opt-in : l\'en-attente est jetée', () async {
      final service = buildService()..updateAccount(uid: 'u1', optedIn: true);
      now = now.add(const Duration(minutes: 10));
      service.updateAccount(uid: 'u1', optedIn: false);
      service.handleLifecycle(AppLifecycleState.paused);
      await service.flush();
      expect(store.writes, isEmpty);
    });

    test('un jour ne dépasse jamais les bornes des règles', () async {
      store = _FakeUsageDayStore({
        '20261216': const UsageDayCounts(seconds: 86000, opens: 500),
      });
      final service = buildService()..updateAccount(uid: 'u1', optedIn: true);
      now = now.add(const Duration(minutes: 30));
      service.handleLifecycle(AppLifecycleState.paused);
      await service.flush();
      expect(store.writes.single.delta, const UsageDayCounts(seconds: 400));
      // Jour plein : plus aucune écriture.
      now = now.add(const Duration(minutes: 1));
      service.handleLifecycle(AppLifecycleState.resumed);
      now = now.add(const Duration(minutes: 10));
      service.handleLifecycle(AppLifecycleState.paused);
      await service.flush();
      expect(store.writes, hasLength(1));
    });
  });
}
