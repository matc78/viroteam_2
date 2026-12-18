import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/members/providers/my_parent_providers.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/providers/session_provider.dart';

/// `true` si le compte connecté a accepté les stats d'usage du vestiaire
/// (`users/{uid}.usageStatsOptIn`) ; `false` sans compte.
final usageStatsOptInProvider = StreamProvider<bool>((ref) {
  final user = ref.watch(firestoreAuthReadyProvider).value;
  if (user == null) return Stream.value(false);
  return ref.watch(usageOptInServiceProvider).watchOptIn(user.uid);
});

/// Le compte connecté a-t-il une équipe de moins de 15 ans dans le club
/// actif ? `false` sans club actif ; `null` tant que ses équipes ou le club
/// chargent (à traiter comme « moins de 15 ans » : ni activation ni mesure).
final activeClubUnder15Provider = Provider<bool?>((ref) {
  final clubId = ref.watch(sessionProvider).activeClubId;
  if (clubId == null) return false;
  return ref.watch(myHasUnder15TeamProvider(clubId));
});

/// Branche la mesure d'usage sur le cycle de vie de l'app et sur le compte
/// connecté et son opt-in : rien n'est mesuré tant que l'opt-in n'est pas lu
/// à vrai pour ce compte, ni pour un compte de moins de 15 ans dans le club
/// actif (ou tant que ce n'est pas connu), même s'il avait opté avant. À
/// garder vivant depuis la racine de l'app (`ref.watch`), comme
/// `analyticsIdentitySyncProvider`.
final usageTrackingSyncProvider = Provider<void>((ref) {
  final service = ref.read(usageTrackingServiceProvider);
  final lifecycle = AppLifecycleListener(
    onStateChange: service.handleLifecycle,
  );
  ref.onDispose(lifecycle.dispose);

  void sync() {
    final uid = ref.read(firestoreAuthReadyProvider).value?.uid;
    final optIn = ref.read(usageStatsOptInProvider);
    // En rechargement (changement de compte), l'ancienne valeur ne compte pas.
    final optedIn = !optIn.isLoading && optIn.value == true;
    final under15 = ref.read(activeClubUnder15Provider);
    service.updateAccount(uid: uid, optedIn: optedIn && under15 == false);
  }

  ref.listen(firestoreAuthReadyProvider, (previous, next) => sync());
  ref.listen(usageStatsOptInProvider, (previous, next) => sync());
  ref.listen(activeClubUnder15Provider, (previous, next) => sync());
  sync();
});
