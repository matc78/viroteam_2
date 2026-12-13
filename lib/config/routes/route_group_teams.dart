import 'package:go_router/go_router.dart';

import 'package:viro_team_v2/config/routes/app_routes.dart';
import 'package:viro_team_v2/features/standings/screens/pool_team_season_screen.dart';
import 'package:viro_team_v2/features/standings/screens/team_standings_screen.dart';
import 'package:viro_team_v2/features/teams/screens/teams_hub_screen.dart';

/// Routes des équipes et classements : hub des équipes (avec gestion),
/// classement de poule fédérale et saison d'une équipe de poule.
List<GoRoute> teamsRoutes() {
  return [
    // Lecture protégée par les règles (membres du club, parents de
    // l'équipe) : pas de garde de droits, un parent n'a pas de fiche.
    GoRoute(
      path: AppRoutes.clubTeamStandings,
      builder: (_, state) => TeamStandingsScreen(
        clubId: state.pathParameters['clubId']!,
        teamId: state.pathParameters['teamId']!,
      ),
    ),
    GoRoute(
      path: AppRoutes.clubTeamStandingsSeason,
      builder: (_, state) => PoolTeamSeasonScreen(
        clubId: state.pathParameters['clubId']!,
        teamId: state.pathParameters['teamId']!,
        poolTeamKey: state.pathParameters['poolTeamKey']!,
      ),
    ),
    GoRoute(
      path: AppRoutes.clubManageTeams,
      redirect: (context, state) {
        final clubId = state.pathParameters['clubId']!;
        return AppRoutes.clubMyTeamsPath(clubId, tab: 'manage');
      },
    ),
    GoRoute(
      path: AppRoutes.clubMyTeams,
      builder: (_, state) {
        final clubId = state.pathParameters['clubId']!;
        final tab = state.uri.queryParameters['tab'];
        return TeamsHubScreen(
          clubId: clubId,
          initialTab: tab == 'manage'
              ? TeamsHubTab.manage
              : TeamsHubTab.mine,
        );
      },
    ),
  ];
}
