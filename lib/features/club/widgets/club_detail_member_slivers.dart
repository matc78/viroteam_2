import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/providers/club_access_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_detail_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_overview_providers.dart';
import 'package:viro_team_v2/features/club/services/club_analytics.dart';
import 'package:viro_team_v2/features/club/widgets/club_audience_switcher.dart';
import 'package:viro_team_v2/features/club/widgets/club_detail_next_event_todo_slivers.dart';
import 'package:viro_team_v2/features/club/widgets/club_detail_section_title.dart';
import 'package:viro_team_v2/features/club/widgets/club_hero_header.dart';
import 'package:viro_team_v2/features/club/widgets/club_shortcuts_grid.dart';
import 'package:viro_team_v2/features/club/widgets/club_management_list.dart';
import 'package:viro_team_v2/features/fees/providers/fee_providers.dart';
import 'package:viro_team_v2/features/members/widgets/my_parent_section.dart';
import 'package:viro_team_v2/features/teams/providers/team_providers.dart';
import 'package:viro_team_v2/models/club.dart';
import 'package:viro_team_v2/models/club_announcement.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/club_member.dart';
import 'package:viro_team_v2/models/club_permission.dart';
import 'package:viro_team_v2/models/club_team.dart';
import 'package:viro_team_v2/models/planning_notice.dart';
import 'package:viro_team_v2/widgets/common/viro_role_badge.dart';

/// Vue membre de la fiche club : en-tête héros, prochain événement / à faire,
/// raccourcis informatifs, « Mon parent » puis bloc gestion (staff).
List<Widget> buildClubDetailMemberSlivers(
  BuildContext context,
  WidgetRef ref, {
  required Club club,
  required ClubMember? member,
  required AsyncValue<ClubEventsState> eventsAsync,
  required AsyncValue<List<ClubAnnouncement>> announcementsAsync,
  required Color memberAccent,
  required Color managementAccent,
  Color? accentSecondary,
  required Set<String> hiddenPendingKeys,
  required Set<String> busyNoticeIds,
  required void Function(ClubEvent event, RsvpStatus status) onSetRsvp,
  required void Function({
    required ClubEvent event,
    required Map<String, ClubTeam> teams,
  })
  onShowEventDetail,
  required void Function({
    required String action,
    required String zone,
    required String route,
    String? badgeOverride,
  })
  onTrackAction,
  required Future<void> Function(PlanningNotice notice) onAcknowledgeNotice,
  required Future<void> Function(PlanningNotice notice) onRestoreNotice,
}) {
  final clubId = club.id;
  final access = ref.watch(clubAccessProvider(clubId));
  final isStaff = access.isStaff;
  final isAdmin = access.isAdmin;
  final summary = ref.watch(clubShortcutsSummaryProvider(clubId));
  final attendanceRate = ref.watch(clubAttendanceRateProvider(clubId)).value;
  final hasActiveSeason =
      ref.watch(activeSeasonProvider(clubId)).value != null;
  final canOpenMembers = access.canOpenMembers;
  final pendingCount = canOpenMembers
      ? ref.watch(pendingTeamMembersProvider(clubId)).value?.length ?? 0
      : 0;
  final latestAnnouncement = announcementsAsync.value?.firstOrNull;

  final heroStats = [
    if (club.memberCount > 0)
      ClubHeroStat(
        icon: ViroIcons.groups,
        label: AppCopy.club.membersCount(club.memberCount),
        onTap: canOpenMembers
            ? () => context.push(AppRoutes.clubMembersPath(clubId))
            : null,
      ),
    if (summary.teamNames != null && summary.teamNames!.isNotEmpty)
      ClubHeroStat(
        icon: ViroIcons.users,
        label: AppCopy.club.heroTeams(summary.teamNames!.length),
        onTap: () => context.push(AppRoutes.clubMyTeamsPath(clubId)),
      ),
    if (attendanceRate != null)
      ClubHeroStat(
        icon: ViroIcons.checkCircle,
        label: AppCopy.club.heroAttendance(attendanceRate),
        onTap: access.canViewAttendance
            ? () => context.push(AppRoutes.clubAttendancePath(clubId))
            : null,
      ),
  ];

  return [
    SliverToBoxAdapter(
      child: ClubHeroHeader(
        club: club,
        accent: memberAccent,
        accentSecondary: accentSecondary,
        role: member == null ? null : viroRoleForMember(member),
        stats: heroStats,
        onEditAppearance: access.can(ClubPermission.manageClubSettings)
            ? () => context.push(AppRoutes.clubAppearancePath(clubId))
            : null,
      ),
    ),
    SliverToBoxAdapter(child: ClubAudienceSwitcher(clubId: clubId)),
    ...buildClubDetailNextEventTodoSlivers(
      context,
      ref,
      club: club,
      eventsAsync: eventsAsync,
      fee: summary.fee,
      accent: memberAccent,
      accentSecondary: accentSecondary,
      hiddenPendingKeys: hiddenPendingKeys,
      busyNoticeIds: busyNoticeIds,
      onSetRsvp: onSetRsvp,
      onShowEventDetail: onShowEventDetail,
      onAcknowledgeNotice: onAcknowledgeNotice,
      onRestoreNotice: onRestoreNotice,
    ),
    if (member != null) ...[
      SliverToBoxAdapter(
        child: ClubDetailSectionTitle(
          title: AppCopy.club.shortcutsSection,
          accentColor: memberAccent,
        ),
      ),
      SliverToBoxAdapter(
        child: ClubShortcutsGrid(
          accentColor: memberAccent,
          shortcuts: buildMemberShortcuts(
            summary: summary,
            latestAnnouncementTitle: latestAnnouncement == null
                ? null
                : _announcementHeadline(latestAnnouncement),
            onPlanning: () => onTrackAction(
              action: ClubAnalytics.actionPlanning,
              zone: ClubAnalytics.zoneShortcut,
              route: AppRoutes.clubPlanningPath(clubId),
            ),
            onTeams: () => onTrackAction(
              action: ClubAnalytics.actionTeams,
              zone: ClubAnalytics.zoneShortcut,
              route: AppRoutes.clubMyTeamsPath(clubId),
            ),
            onAnnouncements: () => onTrackAction(
              action: ClubAnalytics.actionAnnouncements,
              zone: ClubAnalytics.zoneShortcut,
              route: AppRoutes.clubAnnouncementsPath(clubId),
            ),
            onMyFee: hasActiveSeason
                ? () => onTrackAction(
                    action: ClubAnalytics.actionMyFee,
                    zone: ClubAnalytics.zoneShortcut,
                    route: AppRoutes.clubMyFeePath(clubId),
                  )
                : null,
          ),
        ),
      ),
      // « Mon parent » : fiches sans badge d'encadrement (ni Admin ni
      // Entraîneur), quels que soient leurs droits à la carte.
      if (!member.hasStaffBadge)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: ViroSpacing.screenHorizontal,
            ),
            child: MyParentSection(
              club: club,
              member: member,
              accentColor: memberAccent,
            ),
          ),
        ),
      if (isStaff) ...[
        SliverToBoxAdapter(
          child: ClubDetailSectionTitle(
            title: AppCopy.club.clubStaffSection(isAdmin: isAdmin),
            accentColor: managementAccent,
          ),
        ),
        SliverToBoxAdapter(
          child: ClubManagementList(
            access: access,
            accentColor: managementAccent,
            memberCount: club.memberCount,
            pendingCount: pendingCount,
            onMembers: () => onTrackAction(
              action: ClubAnalytics.actionMembers,
              zone: ClubAnalytics.zoneManagement,
              route: AppRoutes.clubMembersPath(clubId),
            ),
            onActivity: () => onTrackAction(
              action: ClubAnalytics.actionActivity,
              zone: ClubAnalytics.zoneManagement,
              route: AppRoutes.clubActivityPath(clubId),
            ),
            onAttendance: () => onTrackAction(
              action: ClubAnalytics.actionAttendance,
              zone: ClubAnalytics.zoneManagement,
              route: AppRoutes.clubAttendancePath(clubId),
            ),
            onFees: () => onTrackAction(
              action: ClubAnalytics.actionFees,
              zone: ClubAnalytics.zoneManagement,
              route: AppRoutes.clubFeesPath(clubId),
            ),
            onAppearance: () => onTrackAction(
              action: ClubAnalytics.actionAppearance,
              zone: ClubAnalytics.zoneManagement,
              route: AppRoutes.clubAppearancePath(clubId),
            ),
            onLocations: () => onTrackAction(
              action: ClubAnalytics.actionLocations,
              zone: ClubAnalytics.zoneManagement,
              route: AppRoutes.clubLocationsPath(clubId),
            ),
            onEquipment: () => onTrackAction(
              action: ClubAnalytics.actionEquipment,
              zone: ClubAnalytics.zoneManagement,
              route: AppRoutes.clubEquipmentPath(clubId),
            ),
            onSettings: () => onTrackAction(
              action: ClubAnalytics.actionSettings,
              zone: ClubAnalytics.zoneManagement,
              route: AppRoutes.clubSettingsPath(clubId),
            ),
          ),
        ),
      ],
    ],
    const SliverToBoxAdapter(child: SizedBox(height: ViroSpacing.xl)),
  ];
}

/// Première ligne d'une annonce, pour la carte de raccourci.
String _announcementHeadline(ClubAnnouncement announcement) =>
    announcement.message.trim().split('\n').first;
