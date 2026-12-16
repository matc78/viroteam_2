import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/club/services/club_analytics.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/providers/usage_tracking_provider.dart';
import 'package:viro_team_v2/widgets/lists/usage_stats_opt_in_list_tile.dart';

/// Réglage « Course au plus accro » : interrupteur lié à l'opt-in d'usage
/// (`users/{uid}.usageStatsOptIn`). Le retrait supprime les compteurs côté
/// serveur. Pour un compte de moins de 15 ans dans le club actif (ou tant que
/// ce n'est pas connu), l'activation est bloquée avec explication mais le
/// retrait reste possible. Optimiste : la valeur choisie s'affiche tout de suite,
/// les taps sont ignorés pendant l'appel, retour arrière si l'appel échoue.
class UsageStatsSettingsSection extends ConsumerStatefulWidget {
  const UsageStatsSettingsSection({super.key});

  @override
  ConsumerState<UsageStatsSettingsSection> createState() =>
      _UsageStatsSettingsSectionState();
}

class _UsageStatsSettingsSectionState
    extends ConsumerState<UsageStatsSettingsSection> {
  /// Valeur choisie, affichée jusqu'à ce que le flux Firestore la rattrape.
  bool? _pending;
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final copy = AppCopy.clubLocker;
    // En chargement (`null`), l'activation reste bloquée par prudence.
    final under15 = ref.watch(activeClubUnder15Provider) != false;
    ref.watch(firestoreAuthReadyProvider); // uid prêt pour `_toggle`
    final optedIn = ref.watch(usageStatsOptInProvider).value == true;
    ref.listen(usageStatsOptInProvider, (previous, next) {
      if (!_busy && next.value == _pending) setState(() => _pending = null);
    });
    final shownValue = _pending ?? optedIn;

    // Valeur réelle toujours affichée ; le retrait reste possible même pour
    // un moins de 15 ans (opt-in donné avant d'arriver en équipe U15).
    return UsageStatsOptInListTile(
      title: copy.usageSettingTitle,
      subtitle: copy.usageSettingSubtitle,
      value: shownValue,
      restrictedReason: under15 ? copy.usageUnder15 : null,
      onChanged: under15 ? (shownValue ? _toggle : null) : _toggle,
    );
  }

  /// Applique [next] via la callable ; erreur sobre et retour arrière si elle
  /// échoue. Tout choix explicite ici compte comme « déjà demandé ».
  Future<void> _toggle(bool next) async {
    if (_busy) return;
    final messenger = ScaffoldMessenger.of(context);
    final error = AppCopy.clubLocker.usageOptInError;
    final optIn = ref.read(usageOptInServiceProvider);
    final prefs = ref.read(usageOptInPreferenceServiceProvider);
    final uid = ref.read(firestoreAuthReadyProvider).value?.uid;
    setState(() {
      _busy = true;
      _pending = next;
    });
    try {
      await optIn.setOptIn(next);
      ref
          .read(clubAnalyticsProvider)
          .trackLockerUsageOptIn(
            accepted: next,
            source: ClubAnalytics.optInSourceSettings,
          );
      if (uid != null) {
        try {
          await prefs.markAsked(uid);
        } catch (_) {}
      }
    } catch (_) {
      if (mounted) setState(() => _pending = null);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error)));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        // Le flux a pu rattraper la valeur pendant l'appel.
        if (ref.read(usageStatsOptInProvider).value == _pending) {
          setState(() => _pending = null);
        }
      }
    }
  }
}
