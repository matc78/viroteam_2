import 'package:go_router/go_router.dart';

import 'package:viro_team_v2/config/routes/app_routes.dart';
import 'package:viro_team_v2/features/planning/screens/add_event_screen.dart';
import 'package:viro_team_v2/features/planning/screens/club_planning_screen.dart';
import 'package:viro_team_v2/features/planning/screens/member_planning_screen.dart';
import 'package:viro_team_v2/widgets/common/club_access_guard.dart';

/// Routes de planning : planning perso, planning du club, création d'événement.
List<GoRoute> planningRoutes() {
  return [
    GoRoute(
      path: AppRoutes.memberPlanning,
      builder: (context, state) => const MemberPlanningScreen(),
    ),
    GoRoute(
      path: AppRoutes.clubAddEvent,
      builder: (_, state) {
        final clubId = state.pathParameters['clubId']!;
        final dateParam = state.uri.queryParameters['date'];
        DateTime? initialDate;
        if (dateParam != null && dateParam.isNotEmpty) {
          initialDate = DateTime.tryParse(dateParam);
        }
        return ClubAccessGuard(
          clubId: clubId,
          allow: (access) => access.canCreateEvents,
          child: AddEventScreen(clubId: clubId, initialDate: initialDate),
        );
      },
    ),
    GoRoute(
      path: AppRoutes.clubPlanning,
      builder: (_, state) {
        final clubId = state.pathParameters['clubId']!;
        final dateParam = state.uri.queryParameters['date'];
        DateTime? initialDate;
        if (dateParam != null && dateParam.isNotEmpty) {
          initialDate = DateTime.tryParse(dateParam);
        }
        final eventIdParam = state.uri.queryParameters['eventId'];
        return ClubPlanningScreen(
          clubId: clubId,
          initialDate: initialDate,
          focusEventId: eventIdParam != null && eventIdParam.isNotEmpty
              ? eventIdParam
              : null,
        );
      },
    ),
  ];
}
