import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_locker_providers.dart';
import 'package:viro_team_v2/features/club/utils/locker_usage_tap.dart';
import 'package:viro_team_v2/features/club/utils/locker_view.dart';
import 'package:viro_team_v2/features/members/providers/my_parent_providers.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/providers/usage_tracking_provider.dart';

/// Tap sur un trophée d'usage : applique [decideUsageTrophyTap] (feuille
/// d'opt-in une seule fois, message, ou classement via [openRanking]).
Future<void> handleUsageTrophyTap(
  BuildContext context,
  WidgetRef ref, {
  required String clubId,
  required LockerTrophy trophy,
  required VoidCallback openRanking,
}) async {
  final uid = ref.read(firestoreAuthReadyProvider).value?.uid;
  final asked = uid == null
      ? true
      : await ref.read(usageOptInPreferenceServiceProvider).wasAsked(uid);
  if (!context.mounted) return;
  final action = decideUsageTrophyTap(
    under15: ref.read(myHasUnder15TeamProvider(clubId)) == true,
    canJoin: uid != null && ref.read(lockerCanJoinUsageRaceProvider(clubId)),
    optedIn: ref.read(usageStatsOptInProvider).value == true,
    asked: asked,
    hasRows: trophy.rows.isNotEmpty,
  );
  final copy = AppCopy.clubLocker;
  switch (action) {
    case LockerUsageTapAction.openRanking:
      openRanking();
    case LockerUsageTapAction.showOptInSheet:
      await _showOptInSheet(context, ref, uid!);
    case LockerUsageTapAction.showUnder15:
      _snack(context, copy.usageUnder15);
    case LockerUsageTapAction.showWaitForSecond:
      _snack(context, copy.usageWaitForSecond);
    case LockerUsageTapAction.showJoinExplanation:
      _snack(context, '${copy.joinRaceBody} ${copy.usageJoinInSettings}');
  }
}

void _snack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Montre la feuille. Fermer sans choisir ne compte pas (elle reviendra) ;
/// accepter ou refuser la range définitivement pour ce compte.
Future<void> _showOptInSheet(
  BuildContext context,
  WidgetRef ref,
  String uid,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final accepted = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => LockerUsageOptInSheet(
      onAccept: () => Navigator.of(sheetContext).pop(true),
      onDecline: () => Navigator.of(sheetContext).pop(false),
    ),
  );
  if (accepted == null) return;
  if (accepted) {
    await _onAccepted(messenger, ref, uid);
  } else {
    await _onDeclined(ref, uid);
  }
}

/// Point unique d'acceptation (futur événement analytics). L'échec laisse la
/// feuille « non vue » pour pouvoir réessayer.
Future<void> _onAccepted(
  ScaffoldMessengerState messenger,
  WidgetRef ref,
  String uid,
) async {
  final error = AppCopy.clubLocker.usageOptInError;
  try {
    await ref.read(usageOptInServiceProvider).setOptIn(true);
    await ref.read(usageOptInPreferenceServiceProvider).markAsked(uid);
  } catch (_) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error)));
  }
}

/// Point unique de refus (futur événement analytics).
Future<void> _onDeclined(WidgetRef ref, String uid) =>
    ref.read(usageOptInPreferenceServiceProvider).markAsked(uid);

/// Contenu de la feuille : texte honnête, puis deux boutons de même poids
/// (refuser est aussi simple qu'accepter).
class LockerUsageOptInSheet extends StatelessWidget {
  const LockerUsageOptInSheet({
    super.key,
    required this.onAccept,
    required this.onDecline,
  });

  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final copy = AppCopy.clubLocker;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(ViroSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: ViroIcon(
                ViroIcons.lockerScreenTime,
                size: 40,
                color: palette.accent,
              ),
            ),
            const SizedBox(height: ViroSpacing.md),
            Text(
              copy.usageOptInTitle,
              textAlign: TextAlign.center,
              style: theme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: palette.brandText,
              ),
            ),
            const SizedBox(height: ViroSpacing.sm),
            Text(
              copy.usageOptInBody,
              textAlign: TextAlign.center,
              style: theme.bodyMedium?.copyWith(color: palette.textSecondary),
            ),
            const SizedBox(height: ViroSpacing.lg),
            SizedBox(
              height: ViroSpacing.buttonHeightMedium,
              child: OutlinedButton(
                onPressed: onAccept,
                child: Text(copy.usageOptInAccept),
              ),
            ),
            const SizedBox(height: ViroSpacing.sm),
            SizedBox(
              height: ViroSpacing.buttonHeightMedium,
              child: OutlinedButton(
                onPressed: onDecline,
                child: Text(copy.usageOptInDecline),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
