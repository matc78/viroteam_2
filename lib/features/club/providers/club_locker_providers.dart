import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/features/club/providers/club_access_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_audience_providers.dart';
import 'package:viro_team_v2/features/club/utils/locker_scopes.dart';
import 'package:viro_team_v2/features/teams/providers/team_providers.dart';
import 'package:viro_team_v2/models/locker_stats.dart';
import 'package:viro_team_v2/providers/service_providers.dart';

/// Périmètres (puces) du vestiaire du club [clubId] pour la cible courante
/// (soi, ou l'enfant sélectionné : vue enfant sans coach ni club).
final lockerScopesProvider = Provider.autoDispose
    .family<List<LockerScope>, String>((ref, clubId) {
  final teams = ref.watch(clubTeamsProvider(clubId)).value ?? const [];
  final target = ref.watch(selectedClubAudienceProvider(clubId));
  return buildLockerScopes(
    teams: teams,
    memberId: target?.memberId,
    access: ref.watch(clubAccessProvider(clubId)),
    childView: target?.isChild ?? false,
  );
});

/// Choix explicite de la puce du vestiaire ; `null` = aucun choix, les
/// consommateurs retombent sur la première puce.
class SelectedLockerScopeIdNotifier extends Notifier<String?> {
  SelectedLockerScopeIdNotifier(this.clubId);

  final String clubId;

  @override
  String? build() => null;

  /// Retient la puce [scopeId].
  void select(String scopeId) => state = scopeId;
}

final selectedLockerScopeIdProvider = NotifierProvider.autoDispose
    .family<SelectedLockerScopeIdNotifier, String?, String>(
  SelectedLockerScopeIdNotifier.new,
);

/// Stats publiques d'une équipe du vestiaire.
final teamLockerStatsProvider = StreamProvider.autoDispose
    .family<TeamLockerStats?, ({String clubId, String teamId})>(
  (ref, key) => ref
      .watch(lockerStatsServiceProvider)
      .watchTeam(clubId: key.clubId, teamId: key.teamId),
);

/// Trophées de composition d'une équipe (coachs et admins).
final teamLockerStaffStatsProvider = StreamProvider.autoDispose
    .family<TeamLockerStaffStats?, ({String clubId, String teamId})>(
  (ref, key) => ref
      .watch(lockerStatsServiceProvider)
      .watchTeamStaff(clubId: key.clubId, teamId: key.teamId),
);

/// Trophées du club entier.
final clubLockerStatsProvider = StreamProvider.autoDispose
    .family<ClubLockerStats?, String>(
  (ref, clubId) =>
      ref.watch(lockerStatsServiceProvider).watchClub(clubId: clubId),
);
