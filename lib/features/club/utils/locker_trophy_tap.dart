import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/features/club/providers/club_showcase_providers.dart';
import 'package:viro_team_v2/features/club/providers/locker_clicker_providers.dart';
import 'package:viro_team_v2/features/club/services/club_analytics.dart';
import 'package:viro_team_v2/features/club/utils/locker_scopes.dart';
import 'package:viro_team_v2/features/club/utils/locker_view.dart';
import 'package:viro_team_v2/features/club/widgets/locker_clicker_sheet.dart';
import 'package:viro_team_v2/features/club/widgets/locker_ranking_sheet.dart';
import 'package:viro_team_v2/features/club/widgets/locker_scope_selector.dart';
import 'package:viro_team_v2/features/club/widgets/locker_usage_tap_handler.dart';
import 'package:viro_team_v2/providers/service_providers.dart';

/// Ouvre [trophy] du périmètre [scope] : la feuille du doigt d'or, l'opt-in
/// des trophées d'usage, sinon le classement complet. Signale l'ouverture
/// (clé du trophée et genre de périmètre, jamais de nom).
void openLockerTrophy(
  BuildContext context,
  WidgetRef ref, {
  required String clubId,
  required LockerScope scope,
  required LockerTrophy trophy,
}) {
  final scopeLabel = lockerScopeShortLabel(scope);

  void track() => ref
      .read(clubAnalyticsProvider)
      .trackLockerTrophyOpened(
        trophyKey: ClubAnalytics.snakeId(trophy.key),
        scopeKind: ClubAnalytics.snakeId(scope.kind),
        role: ref.read(clubAnalyticsRoleProvider(clubId)),
      );

  void openRanking() {
    track();
    LockerRankingSheet.show(context, trophy: trophy, scopeLabel: scopeLabel);
  }

  // Doigt d'or : la feuille du jeu (records seuls hors équipe jouée).
  if (trophy.key == LockerTrophyKey.goldenFinger) {
    track();
    LockerClickerSheet.show(
      context,
      clubId: clubId,
      trophy: trophy,
      scopeLabel: scopeLabel,
      teamId: scope.teamId,
      canPlay:
          scope.kind == LockerScopeKind.playedTeam &&
          ref.read(lockerClickerCanPlayProvider(clubId)),
    );
    return;
  }
  // Trophées d'usage : opt-in / messages avant le classement.
  if (!lockerUsageTrophyKeys.contains(trophy.key)) {
    openRanking();
    return;
  }
  handleUsageTrophyTap(
    context,
    ref,
    clubId: clubId,
    trophy: trophy,
    openRanking: openRanking,
  );
}

/// Trophée de [view] portant la clé [key] (podium compris), `null` sinon.
LockerTrophy? lockerTrophyOf(LockerView view, LockerTrophyKey key) => [
  ?view.podium,
  ...view.trophies,
].where((trophy) => trophy.key == key).firstOrNull;
