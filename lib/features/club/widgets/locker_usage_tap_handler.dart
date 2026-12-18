import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_audience_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_locker_providers.dart';
import 'package:viro_team_v2/features/club/utils/locker_usage_tap.dart';
import 'package:viro_team_v2/features/club/utils/locker_view.dart';
import 'package:viro_team_v2/features/members/providers/my_parent_providers.dart';
import 'package:viro_team_v2/features/settings/providers/analytics_consent_provider.dart';
import 'package:viro_team_v2/features/settings/widgets/analytics_consent_sheet.dart';
import 'package:viro_team_v2/providers/usage_tracking_provider.dart';
import 'package:viro_team_v2/services/analytics_consent_service.dart';

/// Évite d'empiler deux feuilles sur un double tap.
bool _usageTapInFlight = false;

/// Tap sur un trophée d'usage : applique [decideUsageTrophyTap] (écran de
/// mesure d'audience jamais répondu, message, ou classement via
/// [openRanking]). Pas de demande propre à la course : accepter la mesure
/// d'audience y fait entrer (`usageRaceConsentSyncProvider`).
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
  final action = decideUsageTrophyTap(
    under15: ref.read(myHasUnder15TeamProvider(clubId)) == true,
    canJoin: uid != null && ref.read(lockerCanJoinUsageRaceProvider(clubId)),
    optedIn: ref.read(usageStatsOptInProvider).value == true,
    consentUnknown:
        ref.read(analyticsConsentProvider) == AnalyticsConsent.unknown,
    hasRows: trophy.rows.isNotEmpty,
  );
  final copy = AppCopy.clubLocker;
  switch (action) {
    case LockerUsageTapAction.openRanking:
      openRanking();
    case LockerUsageTapAction.askAnalyticsConsent:
      await maybeShowAnalyticsConsent(context, ref);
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
