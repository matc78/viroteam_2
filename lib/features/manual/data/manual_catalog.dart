import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/manual/models/manual_entry.dart';
import 'package:viro_team_v2/features/manual/models/manual_requirement.dart';
import 'package:viro_team_v2/models/club_permission.dart';

/// Zone d'une capture source (1080 × 2424 px), convertie en fractions de
/// l'image recadrée par `tool/build_manual_captures.mjs` (130 px en haut,
/// 60 px en bas).
ManualHighlight _zone(double left, double top, double width, double height) =>
    ManualHighlight(
      left / _sourceWidth,
      (top - _cropTop) / _croppedHeight,
      width / _sourceWidth,
      height / _croppedHeight,
    );

const double _sourceWidth = 1080;
const double _cropTop = 130;
const double _croppedHeight = 2424 - _cropTop - 60;

/// `/conversations` est commune à tous les clubs.
String _conversationsPath(String _) => AppRoutes.conversations;

/// Les réglages de notifications sont communs à tous les clubs.
String _notificationsPath(String _) => AppRoutes.settingsNotifications;

/// Fiches « À la une », dans l'ordre de rotation.
const List<String> manualFeaturedIds = [
  'sparring',
  'important_event',
  'spicy_trophies',
  'team_code',
  'match_lineup',
];

/// Fiches du carrousel « Les plus utiles », dans l'ordre.
const List<String> manualUsefulIds = [
  'important_event',
  'team_code',
  'sparring',
  'convocations',
  'notify_late',
  'prepare_session',
];

/// Toutes les fiches, par rubrique. Une étape = une image de
/// `tool/manual_captures.json` : écran modifié → capture et fiche à jour.
final List<ManualEntry> manualCatalog = [
  // planning
  ManualEntry(
    id: 'create_event',
    category: ManualCategory.planning,
    copy: AppCopy.manual.play.createEvent,
    destination: AppRoutes.clubPlanningPath,
    requirement: const ManualRequirement.coachFlag(
      CoachFlag.canCreateEvents,
      or: ClubPermission.manageEvents,
    ),
    highlights: {
      0: _zone(898, 2182, 136, 136),
      1: _zone(0, 330, 1080, 522),
      2: _zone(42, 2190, 996, 128),
    },
  ),
  ManualEntry(
    id: 'important_event',
    category: ManualCategory.planning,
    copy: AppCopy.manual.play.importantEvent,
    destination: AppRoutes.clubAddEventPath,
    requirement: const ManualRequirement.coachFlag(
      CoachFlag.canCreateEvents,
      or: ClubPermission.manageEvents,
    ),
    highlights: {0: _zone(20, 1350, 1040, 130), 1: _zone(20, 1520, 1040, 190)},
  ),
  ManualEntry(
    id: 'recurring_event',
    category: ManualCategory.planning,
    copy: AppCopy.manual.play.recurringEvent,
    destination: AppRoutes.clubAddEventPath,
    requirement: const ManualRequirement.coachFlag(
      CoachFlag.canCreateEvents,
      or: ClubPermission.manageEvents,
    ),
    highlights: {0: _zone(20, 1350, 1040, 130), 1: _zone(20, 1530, 1040, 120)},
  ),
  ManualEntry(
    id: 'convocations',
    category: ManualCategory.planning,
    copy: AppCopy.manual.play.convocations,
    destination: AppRoutes.clubPlanningPath,
    requirement: const ManualRequirement.coach(or: ClubPermission.manageEvents),
    highlights: {
      0: _zone(64, 1322, 466, 100),
      1: _zone(42, 1050, 996, 140),
      2: _zone(42, 1275, 996, 125),
    },
  ),
  ManualEntry(
    id: 'notify_late',
    category: ManualCategory.planning,
    copy: AppCopy.manual.play.notifyLate,
    destination: AppRoutes.clubPlanningPath,
    requirement: const ManualRequirement.coach(or: ClubPermission.manageEvents),
    highlights: {0: _zone(548, 1207, 466, 98), 1: _zone(548, 1207, 466, 98)},
  ),
  ManualEntry(
    id: 'calendar_sync',
    category: ManualCategory.planning,
    copy: AppCopy.manual.play.calendarSync,
    destination: AppRoutes.clubCalendarSyncPath,
    highlights: {0: _zone(62, 888, 956, 130)},
  ),
  ManualEntry(
    id: 'planning_views',
    category: ManualCategory.planning,
    copy: AppCopy.manual.play.planningViews,
    destination: AppRoutes.clubPlanningPath,
    highlights: {
      0: _zone(42, 325, 332, 104),
      1: _zone(374, 325, 332, 104),
      2: _zone(706, 325, 332, 104),
    },
  ),
  ManualEntry(
    id: 'cancel_event',
    category: ManualCategory.planning,
    copy: AppCopy.manual.play.cancelEvent,
    destination: AppRoutes.clubPlanningPath,
    requirement: const ManualRequirement.coachFlag(
      CoachFlag.canCreateEvents,
      or: ClubPermission.manageEvents,
    ),
    highlights: {0: _zone(63, 1770, 954, 116), 1: _zone(63, 1916, 954, 116)},
  ),
  // teams
  ManualEntry(
    id: 'create_team',
    category: ManualCategory.teams,
    copy: AppCopy.manual.play.createTeam,
    destination: AppRoutes.clubManageTeamsPath,
    requirement: const ManualRequirement.permission(ClubPermission.manageTeams),
    highlights: {0: _zone(497, 2183, 540, 132)},
  ),
  ManualEntry(
    id: 'team_code',
    category: ManualCategory.teams,
    copy: AppCopy.manual.play.teamCode,
    destination: AppRoutes.clubManageTeamsPath,
    requirement: const ManualRequirement.coachFlag(
      CoachFlag.canInvitePlayers,
      or: ClubPermission.manageMembers,
    ),
    highlights: {0: _zone(410, 1848, 254, 122), 1: _zone(63, 1941, 954, 126)},
  ),
  ManualEntry(
    id: 'add_player',
    category: ManualCategory.teams,
    copy: AppCopy.manual.play.addPlayer,
    destination: AppRoutes.clubManageTeamsPath,
    requirement: const ManualRequirement.coachFlag(
      CoachFlag.canManageTeamRoster,
      or: ClubPermission.manageTeams,
    ),
    highlights: {0: _zone(765, 1040, 230, 90), 1: _zone(905, 1310, 116, 100)},
  ),
  ManualEntry(
    id: 'sparring',
    category: ManualCategory.teams,
    copy: AppCopy.manual.play.sparring,
    destination: AppRoutes.clubManageTeamsPath,
    requirement: const ManualRequirement.coachFlag(
      CoachFlag.canManageTeamRoster,
      or: ClubPermission.manageTeams,
    ),
    highlights: {
      0: _zone(750, 1175, 104, 104),
      1: _zone(215, 1210, 240, 78),
      2: _zone(42, 1275, 996, 125),
    },
  ),
  ManualEntry(
    id: 'federation_link',
    category: ManualCategory.teams,
    copy: AppCopy.manual.play.federationLink,
    destination: AppRoutes.clubManageTeamsPath,
    requirement: const ManualRequirement.coach(or: ClubPermission.manageTeams),
    visibility: ManualVisibility.federation,
    highlights: {0: _zone(87, 1985, 906, 124), 1: _zone(63, 2020, 954, 280)},
  ),
  ManualEntry(
    id: 'standings',
    category: ManualCategory.teams,
    copy: AppCopy.manual.play.standings,
    destination: AppRoutes.clubMyTeamsPath,
    requirement: const ManualRequirement.member(needsTeam: true),
    visibility: ManualVisibility.federation,
    highlights: {
      0: _zone(0, 298, 1080, 78),
      1: _zone(370, 865, 336, 108),
      2: _zone(100, 1035, 938, 126),
    },
  ),
  ManualEntry(
    id: 'standings_notifications',
    category: ManualCategory.teams,
    copy: AppCopy.manual.play.standingsNotifications,
    destination: _notificationsPath,
    visibility: ManualVisibility.federation,
    highlights: {0: _zone(965, 165, 104, 104), 1: _zone(84, 1755, 912, 408)},
  ),
  // lineup
  ManualEntry(
    id: 'match_lineup',
    category: ManualCategory.lineup,
    copy: AppCopy.manual.play.matchLineup,
    destination: AppRoutes.clubPlanningPath,
    requirement: const ManualRequirement.coach(),
    visibility: ManualVisibility.lineup,
    highlights: {
      0: _zone(548, 1322, 466, 98),
      1: _zone(42, 1520, 996, 650),
      2: _zone(42, 2190, 996, 128),
    },
  ),
  ManualEntry(
    id: 'saved_lineups',
    category: ManualCategory.lineup,
    copy: AppCopy.manual.play.savedLineups,
    destination: AppRoutes.clubPlanningPath,
    requirement: const ManualRequirement.coach(),
    visibility: ManualVisibility.lineup,
    highlights: {0: _zone(930, 355, 100, 100), 2: _zone(42, 2190, 996, 128)},
  ),
  ManualEntry(
    id: 'prepare_session',
    category: ManualCategory.lineup,
    copy: AppCopy.manual.play.prepareSession,
    destination: AppRoutes.clubPlanningPath,
    requirement: const ManualRequirement.coach(),
    highlights: {
      0: _zone(548, 1322, 466, 98),
      1: _zone(42, 967, 996, 116),
      2: _zone(42, 330, 996, 590),
      3: _zone(905, 915, 90, 96),
    },
  ),
  ManualEntry(
    id: 'draw_drill',
    category: ManualCategory.lineup,
    copy: AppCopy.manual.play.drawDrill,
    destination: AppRoutes.clubPlanningPath,
    requirement: const ManualRequirement.coach(),
    highlights: {
      0: _zone(60, 1150, 490, 98),
      1: _zone(140, 2085, 796, 275),
      2: _zone(885, 172, 180, 100),
    },
  ),
  ManualEntry(
    id: 'session_library',
    category: ManualCategory.lineup,
    copy: AppCopy.manual.play.sessionLibrary,
    destination: AppRoutes.clubPlanningPath,
    requirement: const ManualRequirement.coach(),
    highlights: {0: _zone(42, 1103, 996, 116), 1: _zone(74, 1055, 705, 96)},
  ),
  // locker
  ManualEntry(
    id: 'trophies',
    category: ManualCategory.locker,
    copy: AppCopy.manual.play.trophies,
    destination: AppRoutes.clubLockerPath,
    highlights: {0: _zone(795, 1055, 230, 90)},
  ),
  ManualEntry(
    id: 'spicy_trophies',
    category: ManualCategory.locker,
    copy: AppCopy.manual.play.spicyTrophies,
    destination: AppRoutes.clubLockerPath,
    requirement: const ManualRequirement.coach(
      or: ClubPermission.manageTeams,
      needsTeam: true,
    ),
    highlights: {0: _zone(865, 530, 160, 105), 2: _zone(42, 1535, 996, 170)},
  ),
  ManualEntry(
    id: 'trophy_ranking',
    category: ManualCategory.locker,
    copy: AppCopy.manual.play.trophyRanking,
    destination: AppRoutes.clubLockerPath,
    highlights: {0: _zone(795, 325, 250, 90)},
  ),
  // messages
  ManualEntry(
    id: 'chats',
    category: ManualCategory.messages,
    copy: AppCopy.manual.club.chats,
    destination: _conversationsPath,
    visibility: ManualVisibility.chat,
    highlights: {
      0: _zone(910, 152, 132, 132),
      1: _zone(63, 2166, 954, 130),
      2: _zone(60, 2210, 1000, 130),
    },
  ),
  ManualEntry(
    id: 'create_channel',
    category: ManualCategory.messages,
    copy: AppCopy.manual.club.createChannel,
    destination: _conversationsPath,
    requirement: const ManualRequirement.permission(ClubPermission.manageChat),
    visibility: ManualVisibility.chat,
    highlights: {0: _zone(780, 152, 126, 132), 1: _zone(537, 1862, 375, 114)},
  ),
  ManualEntry(
    id: 'publish_announcement',
    category: ManualCategory.messages,
    copy: AppCopy.manual.club.publishAnnouncement,
    destination: AppRoutes.clubAnnouncementsPath,
    requirement: const ManualRequirement.coachFlag(
      CoachFlag.canPublishTeamAnnouncements,
      or: ClubPermission.manageAnnouncements,
    ),
    highlights: {
      0: _zone(540, 2166, 498, 152),
      1: _zone(63, 955, 954, 380),
      2: _zone(63, 1100, 954, 245),
    },
  ),
  // members
  ManualEntry(
    id: 'import_members',
    category: ManualCategory.members,
    copy: AppCopy.manual.club.importMembers,
    destination: AppRoutes.clubMembersPath,
    requirement: const ManualRequirement.permission(
      ClubPermission.manageMembers,
    ),
    highlights: {0: _zone(975, 172, 84, 90), 1: _zone(63, 2025, 954, 126)},
  ),
  ManualEntry(
    id: 'invite_unregistered',
    category: ManualCategory.members,
    copy: AppCopy.manual.club.inviteUnregistered,
    destination: AppRoutes.clubMembersPath,
    requirement: const ManualRequirement.permission(
      ClubPermission.manageMembers,
    ),
    highlights: {0: _zone(42, 1516, 996, 130)},
  ),
  ManualEntry(
    id: 'member_permissions',
    category: ManualCategory.members,
    copy: AppCopy.manual.club.memberPermissions,
    destination: AppRoutes.clubMembersPath,
    requirement: const ManualRequirement.permission(ClubPermission.admin),
    highlights: {
      0: _zone(552, 1750, 438, 110),
      1: _zone(63, 1405, 954, 300),
      2: _zone(63, 250, 954, 705),
      3: _zone(63, 2190, 954, 128),
    },
  ),
  ManualEntry(
    id: 'invite_parent',
    category: ManualCategory.members,
    copy: AppCopy.manual.club.inviteParent,
    destination: AppRoutes.clubMembersPath,
    requirement: const ManualRequirement.permission(
      ClubPermission.manageMembers,
    ),
    highlights: {0: _zone(552, 1875, 438, 110), 1: _zone(63, 1835, 954, 175)},
  ),
  ManualEntry(
    id: 'member_sheet',
    category: ManualCategory.members,
    copy: AppCopy.manual.club.memberSheet,
    destination: AppRoutes.clubMembersPath,
    requirement: const ManualRequirement.permission(
      ClubPermission.manageMembers,
    ),
    highlights: {0: _zone(226, 848, 225, 90), 1: _zone(63, 2062, 954, 132)},
  ),
  // club
  ManualEntry(
    id: 'fees_tracking',
    category: ManualCategory.club,
    copy: AppCopy.manual.club.feesTracking,
    destination: AppRoutes.clubFeesPath,
    requirement: const ManualRequirement.permission(ClubPermission.viewFees),
    highlights: {0: _zone(199, 1558, 836, 104), 1: _zone(42, 510, 996, 378)},
  ),
  ManualEntry(
    id: 'fees_setup',
    category: ManualCategory.club,
    copy: AppCopy.manual.club.feesSetup,
    destination: AppRoutes.clubFeesPath,
    requirement: const ManualRequirement.permission(ClubPermission.manageFees),
    highlights: {0: _zone(42, 645, 996, 415), 1: _zone(60, 1735, 415, 104)},
  ),
  ManualEntry(
    id: 'attendance',
    category: ManualCategory.club,
    copy: AppCopy.manual.club.attendance,
    destination: AppRoutes.clubAttendancePath,
    requirement: const ManualRequirement.attendance(),
    highlights: {0: _zone(42, 472, 996, 106)},
  ),
  ManualEntry(
    id: 'activity_log',
    category: ManualCategory.club,
    copy: AppCopy.manual.club.activityLog,
    destination: AppRoutes.clubActivityPath,
    requirement: const ManualRequirement.permission(
      ClubPermission.viewActivity,
    ),
  ),
  ManualEntry(
    id: 'club_look',
    category: ManualCategory.club,
    copy: AppCopy.manual.club.clubLook,
    destination: AppRoutes.clubAppearancePath,
    requirement: const ManualRequirement.permission(
      ClubPermission.manageClubSettings,
    ),
    highlights: {0: _zone(380, 405, 320, 330), 1: _zone(42, 826, 996, 890)},
  ),
  ManualEntry(
    id: 'equipment',
    category: ManualCategory.club,
    copy: AppCopy.manual.club.equipment,
    destination: AppRoutes.clubEquipmentPath,
    requirement: const ManualRequirement.permission(
      ClubPermission.manageEquipment,
    ),
    highlights: {0: _zone(898, 2180, 138, 138)},
  ),
  ManualEntry(
    id: 'coach_rights',
    category: ManualCategory.club,
    copy: AppCopy.manual.club.coachRights,
    destination: AppRoutes.clubSettingsPath,
    requirement: const ManualRequirement.permission(ClubPermission.admin),
    highlights: {0: _zone(42, 2065, 996, 299), 1: _zone(42, 893, 996, 1175)},
  ),
];
