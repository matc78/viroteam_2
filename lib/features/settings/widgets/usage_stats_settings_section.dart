import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/members/providers/my_parent_providers.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/providers/session_provider.dart';
import 'package:viro_team_v2/providers/usage_tracking_provider.dart';
import 'package:viro_team_v2/widgets/lists/usage_stats_opt_in_list_tile.dart';

/// Réglage « Course au plus accro » : interrupteur lié à l'opt-in d'usage
/// (`users/{uid}.usageStatsOptIn`). Le retrait supprime les compteurs côté
/// serveur. Désactivé, avec explication, pour un compte de moins de 15 ans
/// dans le club actif.
class UsageStatsSettingsSection extends ConsumerWidget {
  const UsageStatsSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final copy = AppCopy.clubLocker;
    final clubId = ref.watch(sessionProvider).activeClubId;
    final under15 =
        clubId != null && ref.watch(myHasUnder15TeamProvider(clubId)) == true;
    final optedIn = ref.watch(usageStatsOptInProvider).value == true;

    return UsageStatsOptInListTile(
      title: copy.usageSettingTitle,
      subtitle: copy.usageSettingSubtitle,
      value: optedIn && !under15,
      disabledReason: copy.usageUnder15,
      onChanged: under15
          ? null
          : (next) => _toggle(context, ref, next, copy.usageOptInError),
    );
  }

  /// Applique [next] via la callable ; erreur sobre si elle échoue.
  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref,
    bool next,
    String errorMessage,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(usageOptInServiceProvider).setOptIn(next);
    } catch (_) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(errorMessage)));
    }
  }
}
