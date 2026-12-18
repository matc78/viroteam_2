import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/club/services/club_analytics.dart';
import 'package:viro_team_v2/features/settings/providers/analytics_consent_provider.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/providers/usage_tracking_provider.dart';
import 'package:viro_team_v2/services/analytics_consent_service.dart';

/// Inscription à la course au plus accro voulue par le consentement à la
/// mesure d'audience, ou `null` s'il n'y a rien à changer.
///
/// Un seul consentement (l'écran le mentionne) : accepté → dans la course,
/// sauf compte de moins de 15 ans dans le club actif ou âge pas encore
/// connu ([under15] différent de `false`) ; refusé → hors de la course.
/// Jamais demandé : on ne touche à rien.
bool? usageRaceTarget({
  required AnalyticsConsent consent,
  required bool optedIn,
  required bool? under15,
}) => switch (consent) {
  AnalyticsConsent.granted when !optedIn && under15 == false => true,
  AnalyticsConsent.denied when optedIn => false,
  _ => null,
};

/// Aligne `users/{uid}.usageStatsOptIn` sur le consentement à la mesure
/// d'audience de l'appareil (voir [usageRaceTarget]) via la callable ; un
/// échec est réessayé au retour au premier plan ou au prochain changement.
/// À garder vivant depuis la racine de l'app, comme
/// `usageTrackingSyncProvider`.
final usageRaceConsentSyncProvider = Provider<void>((ref) {
  var inFlight = false;

  Future<void> sync() async {
    if (inFlight) return;
    final uid = ref.read(firestoreAuthReadyProvider).value?.uid;
    final optIn = ref.read(usageStatsOptInProvider);
    if (uid == null || optIn.isLoading || !optIn.hasValue) return;
    final target = usageRaceTarget(
      consent: ref.read(analyticsConsentProvider),
      optedIn: optIn.requireValue,
      under15: ref.read(activeClubUnder15Provider),
    );
    if (target == null) return;
    inFlight = true;
    try {
      await ref.read(usageOptInServiceProvider).setOptIn(target);
      ref
          .read(clubAnalyticsProvider)
          .trackLockerUsageOptIn(
            accepted: target,
            source: ClubAnalytics.optInSourceAnalyticsConsent,
          );
    } catch (_) {
      // Réessayé au retour au premier plan ou au prochain changement de
      // compte, d'âge ou de choix.
    } finally {
      inFlight = false;
    }
  }

  // Un échec (hors ligne) ne reste pas bloqué jusqu'au prochain changement.
  final lifecycle = AppLifecycleListener(onResume: sync);
  ref.onDispose(lifecycle.dispose);

  ref.listen(firestoreAuthReadyProvider, (_, _) => sync());
  ref.listen(usageStatsOptInProvider, (_, _) => sync());
  ref.listen(analyticsConsentProvider, (_, _) => sync());
  ref.listen(activeClubUnder15Provider, (_, _) => sync());
  sync();
});
