import 'package:go_router/go_router.dart';

import 'package:viro_team_v2/config/routes/app_routes.dart';
import 'package:viro_team_v2/features/announcements/screens/club_announcements_screen.dart';
import 'package:viro_team_v2/features/calendar/screens/calendar_sync_screen.dart';
import 'package:viro_team_v2/features/club/screens/club_activity_screen.dart';
import 'package:viro_team_v2/features/club/screens/club_appearance_screen.dart';
import 'package:viro_team_v2/features/club/screens/club_attendance_screen.dart';
import 'package:viro_team_v2/features/club/screens/club_attendance_team_screen.dart';
import 'package:viro_team_v2/features/club/screens/club_detail_screen.dart';
import 'package:viro_team_v2/features/club/screens/club_locker_screen.dart';
import 'package:viro_team_v2/features/club/screens/club_locations_screen.dart';
import 'package:viro_team_v2/features/club/screens/club_settings_screen.dart';
import 'package:viro_team_v2/features/clubs/screens/club_selector_screen.dart';
import 'package:viro_team_v2/features/equipment/screens/club_equipment_screen.dart';
import 'package:viro_team_v2/features/fees/screens/admin_fees_screen.dart';
import 'package:viro_team_v2/features/fees/screens/my_fee_screen.dart';
import 'package:viro_team_v2/features/members/screens/club_members_screen.dart';
import 'package:viro_team_v2/models/club_permission.dart';
import 'package:viro_team_v2/services/attendance/attendance_stats.dart';
import 'package:viro_team_v2/widgets/common/club_access_guard.dart';

/// Routes du domaine club : fiche, membres, annonces, cotisations,
/// synchro calendrier, apparence, matériel, activité, présences,
/// réglages et lieux.
List<GoRoute> clubRoutes() {
  return [
    GoRoute(
      path: AppRoutes.clubs,
      builder: (context, state) => const ClubSelectorScreen(),
    ),
    GoRoute(
      path: AppRoutes.clubDetail,
      builder: (_, state) {
        final clubId = state.pathParameters['clubId']!;
        return ClubDetailScreen(clubId: clubId);
      },
    ),
    GoRoute(
      path: AppRoutes.clubLocker,
      builder: (_, state) => ClubLockerScreen(
        clubId: state.pathParameters['clubId']!,
        initialScopeId: state.uri.queryParameters['scope'],
      ),
    ),
    GoRoute(
      path: AppRoutes.clubMembers,
      builder: (_, state) {
        final clubId = state.pathParameters['clubId']!;
        return ClubAccessGuard(
          clubId: clubId,
          allow: (access) => access.canOpenMembers,
          child: ClubMembersScreen(clubId: clubId),
        );
      },
    ),
    GoRoute(
      path: AppRoutes.clubAnnouncements,
      builder: (_, state) {
        final clubId = state.pathParameters['clubId']!;
        return ClubAnnouncementsScreen(clubId: clubId);
      },
    ),
    GoRoute(
      path: AppRoutes.clubMyFee,
      builder: (_, state) {
        final clubId = state.pathParameters['clubId']!;
        return MyFeeScreen(clubId: clubId);
      },
    ),
    GoRoute(
      path: AppRoutes.clubFeePay,
      builder: (_, state) {
        final clubId = state.pathParameters['clubId']!;
        // Deep link legacy `/fees/pay` → même écran que `/fees/mine`
        // (checkout via FeeCheckoutSheet sur MyFeeScreen).
        return MyFeeScreen(clubId: clubId);
      },
    ),
    GoRoute(
      path: AppRoutes.clubFees,
      builder: (_, state) {
        final clubId = state.pathParameters['clubId']!;
        return ClubAccessGuard(
          clubId: clubId,
          allow: (access) => access.can(ClubPermission.viewFees),
          deniedRedirect: AppRoutes.clubMyFeePath(clubId),
          child: AdminFeesScreen(clubId: clubId),
        );
      },
    ),
    GoRoute(
      path: AppRoutes.clubCalendarSync,
      builder: (_, state) {
        final clubId = state.pathParameters['clubId']!;
        return CalendarSyncScreen(
          clubId: clubId,
          eventId: state.uri.queryParameters['eventId'],
        );
      },
    ),
    GoRoute(
      path: AppRoutes.clubAppearance,
      builder: (_, state) {
        final clubId = state.pathParameters['clubId']!;
        return ClubAccessGuard(
          clubId: clubId,
          allow: (access) => access.can(ClubPermission.manageClubSettings),
          child: ClubAppearanceScreen(clubId: clubId),
        );
      },
    ),
    GoRoute(
      path: AppRoutes.clubEquipment,
      builder: (_, state) {
        final clubId = state.pathParameters['clubId']!;
        return ClubAccessGuard(
          clubId: clubId,
          allow: (access) => access.can(ClubPermission.manageEquipment),
          child: ClubEquipmentScreen(clubId: clubId),
        );
      },
    ),
    GoRoute(
      path: AppRoutes.clubActivity,
      builder: (_, state) {
        final clubId = state.pathParameters['clubId']!;
        return ClubAccessGuard(
          clubId: clubId,
          allow: (access) => access.can(ClubPermission.viewActivity),
          child: ClubActivityScreen(clubId: clubId),
        );
      },
    ),
    GoRoute(
      path: AppRoutes.clubAttendance,
      builder: (_, state) {
        final clubId = state.pathParameters['clubId']!;
        return ClubAccessGuard(
          clubId: clubId,
          allow: (access) => access.canViewAttendance,
          child: ClubAttendanceScreen(clubId: clubId),
        );
      },
    ),
    GoRoute(
      path: AppRoutes.clubAttendanceTeam,
      builder: (_, state) {
        final clubId = state.pathParameters['clubId']!;
        final period = AttendancePeriod.values
                .where((p) => p.name == state.uri.queryParameters['period'])
                .firstOrNull ??
            AttendancePeriod.last30Days;
        return ClubAccessGuard(
          clubId: clubId,
          allow: (access) => access.canViewAttendance,
          child: ClubAttendanceTeamScreen(
            clubId: clubId,
            teamId: state.pathParameters['teamId']!,
            period: period,
          ),
        );
      },
    ),
    GoRoute(
      path: AppRoutes.clubSettings,
      builder: (_, state) {
        final clubId = state.pathParameters['clubId']!;
        return ClubAccessGuard(
          clubId: clubId,
          allow: (access) => access.can(ClubPermission.manageClubSettings),
          child: ClubSettingsScreen(clubId: clubId),
        );
      },
    ),
    GoRoute(
      path: AppRoutes.clubLocations,
      builder: (_, state) {
        final clubId = state.pathParameters['clubId']!;
        return ClubAccessGuard(
          clubId: clubId,
          allow: (access) => access.can(ClubPermission.manageClubSettings),
          child: ClubLocationsScreen(clubId: clubId),
        );
      },
    ),
  ];
}
