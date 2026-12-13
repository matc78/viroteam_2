import 'package:viro_team_v2/models/club_access.dart';
import 'package:viro_team_v2/models/club_member.dart';
import 'package:viro_team_v2/models/club_permission.dart';

/// Droits du compte connecté pour l'écran membres (fiche + réglages coach
/// du club). Lecture seule : l'écran s'abonne au provider d'accès.
class MemberRosterPermissions {
  const MemberRosterPermissions(this.access);

  final ClubAccess access;

  /// Ajouter / inviter : droit membres, ou coach autorisé à inviter.
  bool get canAdd => access.canAddMembers;

  /// Gestion des membres : contacts, parents, retrait, invitations groupées.
  bool get canManageMembers => access.can(ClubPermission.manageMembers);

  /// Ajout à une équipe : droit équipes, ou coach autorisé (ses équipes).
  bool get canManageRoster =>
      access.can(ClubPermission.manageTeams) ||
      access.coachCan(CoachFlag.canManageTeamRoster);

  /// Sélection multiple : invitations et/ou ajout à une équipe.
  bool get canSelectMembers => canManageMembers || canAdd || canManageRoster;

  /// Bouton « Inviter les non inscrits » (tous) : droit membres.
  bool get canInviteAll => canManageMembers;

  /// Import CSV / Excel : mêmes droits que sur le portail (membres + équipes).
  bool get canImportMembers =>
      canManageMembers && access.can(ClubPermission.manageTeams);

  /// Retirer [member] : droit membres ; un admin ne se retire que par un
  /// admin (garde « dernier admin » côté serveur).
  bool canRemove(ClubMember member) =>
      canManageMembers && (!member.isAdmin || access.isAdmin);
}
