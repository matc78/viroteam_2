import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/features/club/providers/club_access_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_audience_providers.dart';
import 'package:viro_team_v2/features/club/utils/locker_scopes.dart';
import 'package:viro_team_v2/features/club/utils/locker_view.dart';
import 'package:viro_team_v2/features/teams/providers/team_providers.dart';
import 'package:viro_team_v2/models/locker_stats.dart';
import 'package:viro_team_v2/providers/service_providers.dart';

/// Périmètres (puces) du vestiaire du club [clubId] pour la cible courante
/// (soi, ou l'enfant sélectionné : vue enfant sans coach ni club).
///
/// En chargement tant que les équipes, les droits ou la cible ne sont pas
/// connus (sinon la liste vide passerait pour « aucune équipe »).
final lockerScopesProvider = Provider.autoDispose
    .family<AsyncValue<List<LockerScope>>, String>((ref, clubId) {
  final teamsAsync = ref.watch(clubTeamsProvider(clubId));
  final accessLoading = ref.watch(clubAccessLoadingProvider(clubId));
  final audienceResolving = ref.watch(clubAudienceResolvingProvider(clubId));
  final teams = teamsAsync.value;
  if (teams == null) {
    return teamsAsync.hasError
        ? AsyncValue.error(teamsAsync.error!, teamsAsync.stackTrace!)
        : const AsyncValue.loading();
  }
  if (accessLoading || audienceResolving) return const AsyncValue.loading();
  final target = ref.watch(selectedClubAudienceProvider(clubId));
  return AsyncValue.data(
    buildLockerScopes(
      teams: teams,
      memberId: target?.memberId,
      access: ref.watch(clubAccessProvider(clubId)),
      childView: target?.isChild ?? false,
    ),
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

/// Puce active du vestiaire : le choix explicite s'il existe encore parmi
/// les puces, sinon la première ; `null` sans aucune puce.
final activeLockerScopeProvider = Provider.autoDispose
    .family<LockerScope?, String>((ref, clubId) {
  final scopes = ref.watch(lockerScopesProvider(clubId)).value ?? const [];
  if (scopes.isEmpty) return null;
  final selectedId = ref.watch(selectedLockerScopeIdProvider(clubId));
  return scopes.where((scope) => scope.id == selectedId).firstOrNull ??
      scopes.first;
});

/// Fiche mise en avant dans le vestiaire : la cible courante (soi, ou
/// l'enfant sélectionné), comme [lockerScopesProvider].
final lockerMeIdProvider = Provider.autoDispose.family<String?, String>(
  (ref, clubId) => ref.watch(selectedClubAudienceProvider(clubId))?.memberId,
);

/// Contenu du vestiaire pour la puce active. Ne lit les trophées de
/// composition que si la puce les montre (les règles les refusent sinon) et
/// le document club que pour la puce club. Le fantôme (absences) suit
/// l'interrupteur de l'équipe en direct : coupé, il disparaît sans attendre
/// le calcul de la nuit.
final lockerViewProvider = Provider.autoDispose
    .family<AsyncValue<LockerView>, String>((ref, clubId) {
  final scope = ref.watch(activeLockerScopeProvider(clubId));
  if (scope == null) return const AsyncValue.data(LockerView());
  final meId = ref.watch(lockerMeIdProvider(clubId));

  if (scope.kind == LockerScopeKind.club) {
    return ref.watch(clubLockerStatsProvider(clubId)).whenData(
          (club) => buildLockerView(scope: scope, club: club, meId: meId),
        );
  }
  final key = (clubId: clubId, teamId: scope.teamId!);
  final staff = scope.showsLineupTrophies
      ? ref.watch(teamLockerStaffStatsProvider(key)).value
      : null;
  final spicy = (ref.watch(clubTeamsProvider(clubId)).value ?? const [])
      .where((team) => team.id == scope.teamId)
      .firstOrNull
      ?.lockerSpicyTrophies;
  return ref.watch(teamLockerStatsProvider(key)).whenData(
        (team) => buildLockerView(
          scope: scope,
          team: team,
          staff: staff,
          meId: meId,
          showsAbsences: spicy ?? false,
        ),
      );
});

/// Phrase de défi de la carte perso ; vide sans carte ou sans classement.
final lockerChallengeProvider = Provider.autoDispose
    .family<String, String>((ref, clubId) {
  final view = ref.watch(lockerViewProvider(clubId)).value;
  final meId = ref.watch(lockerMeIdProvider(clubId));
  final presence = view?.podium;
  if (view?.card == null || presence == null || meId == null) return '';
  return lockerChallengeLine(presence: presence, meId: meId);
});
