import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_locker_providers.dart';
import 'package:viro_team_v2/features/club/utils/locker_scopes.dart';
import 'package:viro_team_v2/features/club/utils/team_showcase.dart';
import 'package:viro_team_v2/features/standings/providers/standings_providers.dart';
import 'package:viro_team_v2/features/teams/providers/team_providers.dart';
import 'package:viro_team_v2/features/teams/utils/team_category_groups.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/providers/service_providers.dart';

/// Clé d'une équipe du club.
typedef ClubTeamKey = ({String clubId, String teamId});

/// Équipes de la bande « Ton équipe » : les périmètres d'équipe du vestiaire
/// (jouées puis coachées), dans leur ordre ; vide pendant le chargement.
final showcaseScopesProvider = Provider.autoDispose
    .family<List<LockerScope>, String>((ref, clubId) {
      final scopes = ref.watch(lockerScopesProvider(clubId)).value ?? const [];
      return [
        for (final scope in scopes)
          if (scope.teamId != null) scope,
      ];
    });

/// Équipe affichée dans la bande de la fiche club (index de page). État
/// propre à la page, distinct de la puce choisie dans le vestiaire ; toujours
/// ramené dans les bornes de [showcaseScopesProvider].
class ShowcaseTeamIndexNotifier extends Notifier<int> {
  ShowcaseTeamIndexNotifier(this.clubId);

  final String clubId;
  int _requested = 0;

  @override
  int build() =>
      _clamp(_requested, ref.watch(showcaseScopesProvider(clubId)).length);

  /// Affiche l'équipe d'index [index].
  void select(int index) {
    _requested = index;
    state = _clamp(index, ref.read(showcaseScopesProvider(clubId)).length);
  }

  static int _clamp(int index, int count) =>
      count == 0 ? 0 : index.clamp(0, count - 1);
}

/// Index de l'équipe affichée dans la bande du club [clubId].
final showcaseTeamIndexProvider = NotifierProvider.autoDispose
    .family<ShowcaseTeamIndexNotifier, int, String>(
      ShowcaseTeamIndexNotifier.new,
    );

/// Périmètre affiché par la page (têtes d'affiche, ta saison) : l'équipe de
/// la bande ; sans équipe, le périmètre Club s'il existe ; sinon `null`.
final showcaseScopeProvider = Provider.autoDispose.family<LockerScope?, String>(
  (ref, clubId) {
    final teams = ref.watch(showcaseScopesProvider(clubId));
    if (teams.isNotEmpty) {
      return teams[ref.watch(showcaseTeamIndexProvider(clubId))];
    }
    final scopes = ref.watch(lockerScopesProvider(clubId)).value ?? const [];
    return scopes
        .where((scope) => scope.kind == LockerScopeKind.club)
        .firstOrNull;
  },
);

/// Couleur de catégorie de chaque équipe du club, par id (avatars des
/// trophées d'équipe dans les têtes d'affiche).
final showcaseTeamTonesProvider = Provider.autoDispose
    .family<Map<String, Color>, String>((ref, clubId) {
      final tones = ref.watch(teamCategoryTonesProvider(clubId));
      final teams = ref.watch(clubTeamsProvider(clubId)).value ?? const [];
      return {
        for (final team in teams)
          team.id: teamCategoryToneOf(tones, team).color,
      };
    });

/// Événements à venir d'une équipe (prochain match de la bande).
final teamUpcomingEventsProvider = StreamProvider.autoDispose
    .family<List<ClubEvent>, ClubTeamKey>((ref, key) {
      final auth = ref.watch(firestoreAuthReadyProvider).value;
      if (auth == null) return Stream.value(const <ClubEvent>[]);
      return ref
          .read(eventServiceProvider)
          .watchUpcomingTeamEvents(clubId: key.clubId, teamId: key.teamId);
    });

/// Bande « Ton équipe » d'une équipe : en chargement tant que l'équipe
/// n'est pas connue ; stats, classement et prochain match complètent la
/// bande à mesure qu'ils arrivent.
final teamShowcaseProvider = Provider.autoDispose
    .family<AsyncValue<TeamShowcaseData>, ClubTeamKey>((ref, key) {
      final teamsAsync = ref.watch(clubTeamsProvider(key.clubId));
      final team = (teamsAsync.value ?? const [])
          .where((team) => team.id == key.teamId)
          .firstOrNull;
      if (team == null) {
        return teamsAsync.hasError
            ? AsyncValue.error(teamsAsync.error!, teamsAsync.stackTrace!)
            : const AsyncValue.loading();
      }
      return AsyncValue.data(
        buildTeamShowcase(
          team: team,
          stats: ref.watch(teamLockerStatsProvider(key)).value,
          standings: team.federation == null
              ? null
              : ref.watch(teamStandingsProvider(key)).value,
          upcoming:
              ref.watch(teamUpcomingEventsProvider(key)).value ?? const [],
          now: DateTime.now(),
        ),
      );
    });
