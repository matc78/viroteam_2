import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/features/club/providers/club_detail_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_showcase_providers.dart';
import 'package:viro_team_v2/features/club/services/club_analytics.dart';
import 'package:viro_team_v2/features/club/utils/club_menu_sections.dart';
import 'package:viro_team_v2/features/club/widgets/club_menu_overlay.dart';
import 'package:viro_team_v2/features/club/widgets/my_parents_sheet.dart';
import 'package:viro_team_v2/models/club.dart';
import 'package:viro_team_v2/providers/service_providers.dart';

/// Menu de la fiche club ([ClubMenuOverlay]) branché sur les droits du
/// compte ([clubMenuSectionsProvider]) : chaque entrée ouvre l'écran
/// existant (ou la feuille « Mon parent ») et est signalée en zone `menu`.
class ClubDetailMenu extends ConsumerWidget {
  const ClubDetailMenu({super.key, required this.club});

  final Club club;

  /// Id analytics stable de [action] ([ClubAnalytics]).
  static String analyticsAction(ClubMenuAction action) => switch (action) {
    ClubMenuAction.planning => ClubAnalytics.actionPlanning,
    ClubMenuAction.myTeams => ClubAnalytics.actionTeams,
    ClubMenuAction.locker => ClubAnalytics.actionLocker,
    ClubMenuAction.announcements => ClubAnalytics.actionAnnouncements,
    ClubMenuAction.myFee => ClubAnalytics.actionMyFee,
    ClubMenuAction.myParents => ClubAnalytics.actionMyParents,
    ClubMenuAction.members => ClubAnalytics.actionMembers,
    ClubMenuAction.activity => ClubAnalytics.actionActivity,
    ClubMenuAction.attendance => ClubAnalytics.actionAttendance,
    ClubMenuAction.fees => ClubAnalytics.actionFees,
    ClubMenuAction.locations => ClubAnalytics.actionLocations,
    ClubMenuAction.equipment => ClubAnalytics.actionEquipment,
    ClubMenuAction.appearance => ClubAnalytics.actionAppearance,
    ClubMenuAction.settings => ClubAnalytics.actionSettings,
  };

  /// Route de [action] pour le club [clubId] ; `null` pour « Mon parent »
  /// (feuille, pas d'écran).
  static String? route(ClubMenuAction action, String clubId) =>
      switch (action) {
        ClubMenuAction.planning => AppRoutes.clubPlanningPath(clubId),
        ClubMenuAction.myTeams => AppRoutes.clubMyTeamsPath(clubId),
        ClubMenuAction.locker => AppRoutes.clubLockerPath(clubId),
        ClubMenuAction.announcements => AppRoutes.clubAnnouncementsPath(clubId),
        ClubMenuAction.myFee => AppRoutes.clubMyFeePath(clubId),
        ClubMenuAction.myParents => null,
        ClubMenuAction.members => AppRoutes.clubMembersPath(clubId),
        ClubMenuAction.activity => AppRoutes.clubActivityPath(clubId),
        ClubMenuAction.attendance => AppRoutes.clubAttendancePath(clubId),
        ClubMenuAction.fees => AppRoutes.clubFeesPath(clubId),
        ClubMenuAction.locations => AppRoutes.clubLocationsPath(clubId),
        ClubMenuAction.equipment => AppRoutes.clubEquipmentPath(clubId),
        ClubMenuAction.appearance => AppRoutes.clubAppearancePath(clubId),
        ClubMenuAction.settings => AppRoutes.clubSettingsPath(clubId),
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clubId = club.id;
    final analytics = ref.read(clubAnalyticsProvider);
    final role = ref.watch(clubAnalyticsRoleProvider(clubId));

    void select(ClubMenuAction action) {
      analytics.trackActionTapped(
        action: analyticsAction(action),
        role: role,
        zone: ClubAnalytics.zoneMenu,
      );
      final path = route(action, clubId);
      if (path != null) {
        context.push(path);
        return;
      }
      final member = ref.read(clubMemberProvider(clubId)).value;
      if (member == null) return;
      MyParentsSheet.show(
        context,
        club: club,
        member: member,
        accentColor: ref.read(clubMemberAccentProvider(clubId)),
      );
    }

    return ClubMenuOverlay(
      sections: ref.watch(clubMenuSectionsProvider(clubId)),
      accentColor: ref.watch(clubMemberAccentProvider(clubId)),
      onOpened: () => analytics.trackMenuOpened(role: role),
      onSelect: select,
    );
  }
}
