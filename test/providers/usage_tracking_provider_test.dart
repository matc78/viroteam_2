import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/members/providers/my_parent_providers.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/providers/session_provider.dart';
import 'package:viro_team_v2/providers/usage_tracking_provider.dart';
import 'package:viro_team_v2/services/usage/usage_session_tracker.dart';
import 'package:viro_team_v2/services/usage/usage_tracking_service.dart';

class _FakeUser extends Fake implements User {
  @override
  String get uid => 'u1';
}

class _FakeSession extends SessionNotifier {
  @override
  SessionState build() => const SessionState(activeClubId: 'c1');
}

class _NoopStore implements UsageDayStore {
  @override
  Future<UsageDayCounts> read(String uid, String dayId) async =>
      const UsageDayCounts();

  @override
  void increment(String uid, String dayId, UsageDayCounts delta) {}
}

/// Monte la synchro avec un compte ayant opté et l'état U15 [under15] dans
/// le club actif ; renvoie le service pour lire `isTracking`.
Future<UsageTrackingService> _sync(bool? under15) async {
  final service = UsageTrackingService(
    store: _NoopStore(),
    checkpointInterval: null,
  );
  final container = ProviderContainer(
    overrides: [
      usageTrackingServiceProvider.overrideWithValue(service),
      firestoreAuthReadyProvider.overrideWith(
        (ref) => Stream.value(_FakeUser()),
      ),
      usageStatsOptInProvider.overrideWith((ref) => Stream.value(true)),
      sessionProvider.overrideWith(_FakeSession.new),
      myHasUnder15TeamProvider('c1').overrideWithValue(under15),
    ],
  );
  addTearDown(container.dispose);
  // Écouté (comme depuis la racine de l'app) : sinon Riverpod le met en pause.
  container.listen(usageTrackingSyncProvider, (_, _) {});
  await container.read(firestoreAuthReadyProvider.future);
  await container.read(usageStatsOptInProvider.future);
  await Future<void>.delayed(Duration.zero);
  return service;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('15 ans et plus ayant opté : mesure démarrée', () async {
    expect((await _sync(false)).isTracking, isTrue);
  });

  test('moins de 15 ans ayant opté : rien n\'est mesuré', () async {
    expect((await _sync(true)).isTracking, isFalse);
  });

  test('âge pas encore connu : rien n\'est mesuré', () async {
    expect((await _sync(null)).isTracking, isFalse);
  });
}
