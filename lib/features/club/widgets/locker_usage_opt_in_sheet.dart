import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_audience_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_locker_providers.dart';
import 'package:viro_team_v2/features/club/services/club_analytics.dart';
import 'package:viro_team_v2/features/club/utils/locker_usage_tap.dart';
import 'package:viro_team_v2/features/club/utils/locker_view.dart';
import 'package:viro_team_v2/features/members/providers/my_parent_providers.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/providers/usage_tracking_provider.dart';
import 'package:viro_team_v2/services/usage/usage_opt_in_preference_service.dart';
import 'package:viro_team_v2/services/usage/usage_opt_in_service.dart';

/// Évite d'empiler deux feuilles sur un double tap.
bool _usageTapInFlight = false;

/// Tap sur un trophée d'usage : applique [decideUsageTrophyTap] (feuille
/// d'opt-in une seule fois, message, ou classement via [openRanking]).
Future<void> handleUsageTrophyTap(
  BuildContext context,
  WidgetRef ref, {
  required String clubId,
  required LockerTrophy trophy,
  required VoidCallback openRanking,
}) async {
  if (_usageTapInFlight) return;
  _usageTapInFlight = true;
  try {
    await _handleTap(context, ref, clubId, trophy, openRanking);
  } finally {
    _usageTapInFlight = false;
  }
}

Future<void> _handleTap(
  BuildContext context,
  WidgetRef ref,
  String clubId,
  LockerTrophy trophy,
  VoidCallback openRanking,
) async {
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
      // Vue enfant : le réglage est celui du parent, pas de pointeur.
      final isChild =
          ref.read(selectedClubAudienceProvider(clubId))?.isChild ?? false;
      _snack(
        context,
        isChild
            ? copy.joinRaceBody
            : '${copy.joinRaceBody} ${copy.usageJoinInSettings}',
      );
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
  // Pris avant l'attente : le widget peut disparaître entre-temps.
  final messenger = ScaffoldMessenger.of(context);
  final optIn = ref.read(usageOptInServiceProvider);
  final prefs = ref.read(usageOptInPreferenceServiceProvider);
  final analytics = ref.read(clubAnalyticsProvider);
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
    await _onAccepted(messenger, optIn, prefs, analytics, uid);
  } else {
    await _onDeclined(prefs, analytics, uid);
  }
}

/// Point unique d'acceptation (`locker_usage_optin` si la callable réussit). L'échec de la
/// callable laisse la feuille « non vue » pour pouvoir réessayer ; mémoriser
/// le choix est hors de ce `try` (un échec local n'annonce pas d'erreur).
Future<void> _onAccepted(
  ScaffoldMessengerState messenger,
  UsageOptInService optIn,
  UsageOptInPreferenceService prefs,
  ClubAnalytics analytics,
  String uid,
) async {
  final error = AppCopy.clubLocker.usageOptInError;
  try {
    await optIn.setOptIn(true);
  } catch (_) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error)));
    return;
  }
  analytics.trackLockerUsageOptIn(
    accepted: true,
    source: ClubAnalytics.optInSourceSheet,
  );
  try {
    await prefs.markAsked(uid);
  } catch (_) {}
}

/// Point unique de refus (`locker_usage_optin` avec `accepted: false`).
Future<void> _onDeclined(
  UsageOptInPreferenceService prefs,
  ClubAnalytics analytics,
  String uid,
) {
  analytics.trackLockerUsageOptIn(
    accepted: false,
    source: ClubAnalytics.optInSourceSheet,
  );
  return prefs.markAsked(uid);
}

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
                size: ViroSpacing.xl,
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
