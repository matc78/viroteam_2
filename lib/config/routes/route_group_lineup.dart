import 'package:go_router/go_router.dart';

import 'package:viro_team_v2/config/routes/app_routes.dart';
import 'package:viro_team_v2/features/lineup/screens/match_lineup_screen.dart';

/// Route de compo de match (titulaires volley) pour une équipe.
List<GoRoute> lineupRoutes() {
  return [
    GoRoute(
      path: AppRoutes.clubMatchLineup,
      builder: (_, state) => MatchLineupScreen(
        clubId: state.pathParameters['clubId']!,
        eventId: state.pathParameters['eventId']!,
      ),
    ),
  ];
}
