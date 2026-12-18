import 'package:flutter/widgets.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/models/club_access.dart';
import 'package:viro_team_v2/models/club_member.dart';
import 'package:viro_team_v2/models/club_permission.dart';

/// Destinations du menu du club (une action = une porte).
enum ClubMenuAction {
  planning,
  myTeams,
  locker,
  announcements,
  myFee,
  myParents,
  members,
  activity,
  attendance,
  fees,
  locations,
  equipment,
  appearance,
  settings,
}

/// Libellé et icône d'une [ClubMenuAction] (repris des raccourcis et de la
/// liste de gestion d'origine).
extension ClubMenuActionDisplay on ClubMenuAction {
  /// Libellé de l'entrée.
  String get label => switch (this) {
    ClubMenuAction.planning => AppCopy.club.actionPlanning,
    ClubMenuAction.myTeams => AppCopy.club.actionMyTeams,
    ClubMenuAction.locker => AppCopy.clubLocker.sectionTitle,
    ClubMenuAction.announcements => AppCopy.club.actionAnnouncements,
    ClubMenuAction.myFee => AppCopy.club.actionMyFee,
    ClubMenuAction.myParents => AppCopy.club.menuMyParents,
    ClubMenuAction.members => AppCopy.club.actionManageMembers,
    ClubMenuAction.activity => AppCopy.club.actionRecentActivity,
    ClubMenuAction.attendance => AppCopy.attendance.entryTitle,
    ClubMenuAction.fees => AppCopy.club.actionFeesTracking,
    ClubMenuAction.locations => AppCopy.club.actionLocations,
    ClubMenuAction.equipment => AppCopy.club.actionEquipment,
    ClubMenuAction.appearance => AppCopy.club.actionAppearance,
    ClubMenuAction.settings => AppCopy.club.actionSettings,
  };

  /// Icône de l'entrée.
  IconData get icon => switch (this) {
    ClubMenuAction.planning => ViroIcons.calendar,
    ClubMenuAction.myTeams => ViroIcons.users,
    ClubMenuAction.locker => ViroIcons.lockerShirt,
    ClubMenuAction.announcements => ViroIcons.megaphone,
    ClubMenuAction.myFee => ViroIcons.payments,
    ClubMenuAction.myParents => ViroIcons.user,
    ClubMenuAction.members => ViroIcons.groups,
    ClubMenuAction.activity => ViroIcons.clock,
    ClubMenuAction.attendance => ViroIcons.attendance,
    ClubMenuAction.fees => ViroIcons.payments,
    ClubMenuAction.locations => ViroIcons.place,
    ClubMenuAction.equipment => ViroIcons.ball,
    ClubMenuAction.appearance => ViroIcons.image,
    ClubMenuAction.settings => ViroIcons.settings,
  };
}

/// Pastilles du menu (0 / `false` : aucune).
class ClubMenuBadges {
  const ClubMenuBadges({
    this.pendingMembers = 0,
    this.planningNotices = 0,
    this.feeDue = false,
  });

  /// Demandes d'équipe en attente (entrée Membres).
  final int pendingMembers;

  /// Avis de planning à traiter (entrée Planning).
  final int planningNotices;

  /// Cotisation à régler (entrée Ma cotisation, pastille « 1 »).
  final bool feeDue;
}

/// Une entrée du menu : [action] et pastille éventuelle ([badgeCount] 0 =
/// aucune).
class ClubMenuEntry {
  const ClubMenuEntry({required this.action, this.badgeCount = 0});

  final ClubMenuAction action;
  final int badgeCount;
}

/// Un groupe d'entrées sous un [title].
class ClubMenuSection {
  const ClubMenuSection({required this.title, required this.entries});

  final String title;
  final List<ClubMenuEntry> entries;
}

/// Construit les sections du menu : « Moi », « Coach », « Club ».
///
/// Mêmes conditions que les raccourcis, la liste de gestion et le bouton
/// Apparence d'origine. Une entrée n'apparaît qu'une fois (la section la plus
/// haute gagne : Coach avant Club pour ce que la seule relation coach ouvre).
///
/// [member] `null` sans [guardianOnly] : aucun menu (comme avant, sans fiche
/// pas de raccourcis). [guardianOnly] : vue d'un parent (Planning, Annonces,
/// cotisation de l'enfant), ni Coach ni Club. [hasUnder15Team] reflète la
/// condition interne de « Mon parent » (équipe de moins de 15 ans).
List<ClubMenuSection> buildClubMenuSections({
  required ClubAccess access,
  required ClubMember? member,
  required bool hasActiveSeason,
  required bool guardianOnly,
  required ClubMenuBadges badges,
  bool hasUnder15Team = true,
}) {
  if (guardianOnly) {
    return [
      ClubMenuSection(
        title: AppCopy.club.menuSectionMe,
        entries: [
          ClubMenuEntry(
            action: ClubMenuAction.planning,
            badgeCount: badges.planningNotices,
          ),
          const ClubMenuEntry(action: ClubMenuAction.locker),
          const ClubMenuEntry(action: ClubMenuAction.announcements),
          ClubMenuEntry(
            action: ClubMenuAction.myFee,
            badgeCount: badges.feeDue ? 1 : 0,
          ),
        ],
      ),
    ];
  }
  if (member == null) return const [];

  final me = <ClubMenuEntry>[
    ClubMenuEntry(
      action: ClubMenuAction.planning,
      badgeCount: badges.planningNotices,
    ),
    const ClubMenuEntry(action: ClubMenuAction.myTeams),
    const ClubMenuEntry(action: ClubMenuAction.locker),
    const ClubMenuEntry(action: ClubMenuAction.announcements),
    if (hasActiveSeason)
      ClubMenuEntry(
        action: ClubMenuAction.myFee,
        badgeCount: badges.feeDue ? 1 : 0,
      ),
    if (!member.hasStaffBadge && hasUnder15Team)
      const ClubMenuEntry(action: ClubMenuAction.myParents),
  ];

  final canEditClub = access.can(ClubPermission.manageClubSettings);
  final membersEntry = access.canOpenMembers
      ? ClubMenuEntry(
          action: ClubMenuAction.members,
          badgeCount: badges.pendingMembers,
        )
      : null;
  // Ce que la seule relation coach ouvre : sans droit club pour la même porte.
  final membersViaCoachOnly =
      access.isTeamCoach &&
      !access.can(ClubPermission.manageMembers) &&
      !access.can(ClubPermission.manageTeams);
  final attendanceViaCoachOnly = access.isTeamCoach && !access.seesWholeClub;

  final coach = <ClubMenuEntry>[
    if (membersEntry != null && membersViaCoachOnly) membersEntry,
    if (access.canViewAttendance && attendanceViaCoachOnly)
      const ClubMenuEntry(action: ClubMenuAction.attendance),
  ];

  final club = <ClubMenuEntry>[
    if (access.isStaff) ...[
      if (membersEntry != null && !membersViaCoachOnly) membersEntry,
      if (access.can(ClubPermission.viewActivity))
        const ClubMenuEntry(action: ClubMenuAction.activity),
      if (access.canViewAttendance && !attendanceViaCoachOnly)
        const ClubMenuEntry(action: ClubMenuAction.attendance),
      if (access.can(ClubPermission.viewFees))
        const ClubMenuEntry(action: ClubMenuAction.fees),
      if (canEditClub) const ClubMenuEntry(action: ClubMenuAction.appearance),
      if (canEditClub) const ClubMenuEntry(action: ClubMenuAction.locations),
      if (access.can(ClubPermission.manageEquipment))
        const ClubMenuEntry(action: ClubMenuAction.equipment),
      if (canEditClub) const ClubMenuEntry(action: ClubMenuAction.settings),
    ],
  ];

  return [
    ClubMenuSection(title: AppCopy.club.menuSectionMe, entries: me),
    if (coach.isNotEmpty)
      ClubMenuSection(title: AppCopy.club.menuSectionCoach, entries: coach),
    if (club.isNotEmpty)
      ClubMenuSection(title: AppCopy.club.menuSectionClub, entries: club),
  ];
}
