import 'package:viro_team_v2/models/club_access.dart';
import 'package:viro_team_v2/models/club_permission.dart';

/// Pourquoi l'action d'une fiche est refusée dans un club. Ordre = priorité :
/// avec plusieurs clubs, on affiche la cause la plus proche d'un accès.
enum ManualDenial {
  /// Le club a fermé cette capacité à ses coachs.
  closedByClub,

  /// Il faut être dans une équipe du club.
  noTeam,

  /// Il faut entraîner une équipe.
  coachOnly,

  /// Il manque un droit club.
  adminOnly,
}

enum _Kind { member, attendance, permission, coachFlag, coach }

/// Ce qu'il faut dans un club pour y utiliser la fonctionnalité d'une fiche.
/// Évalué sur les droits réels ([ClubAccess]).
class ManualRequirement {
  /// Ouvert à tous les membres du club, joueurs compris ; [needsTeam] : à
  /// condition d'être dans une équipe.
  const ManualRequirement.member({bool needsTeam = false})
    : this._(_Kind.member, needsTeam: needsTeam);

  /// Page Présences : même condition que sa route.
  const ManualRequirement.attendance() : this._(_Kind.attendance);

  /// Demande un droit club.
  const ManualRequirement.permission(ClubPermission permission)
    : this._(_Kind.permission, permission: permission);

  /// Demande une capacité de coach réglée par le club, ou le droit [or].
  const ManualRequirement.coachFlag(
    CoachFlag flag, {
    required ClubPermission or,
  }) : this._(_Kind.coachFlag, flag: flag, permission: or);

  /// Demande d'entraîner une équipe, ou le droit [or] s'il est fourni ;
  /// [needsTeam] : à condition, avec ce droit, d'être dans une équipe.
  const ManualRequirement.coach({ClubPermission? or, bool needsTeam = false})
    : this._(_Kind.coach, permission: or, needsTeam: needsTeam);

  const ManualRequirement._(
    this._kind, {
    ClubPermission? permission,
    CoachFlag? flag,
    bool needsTeam = false,
  }) : _permission = permission,
       _flag = flag,
       _needsTeam = needsTeam;

  final _Kind _kind;
  final ClubPermission? _permission;
  final CoachFlag? _flag;
  final bool _needsTeam;

  /// Pastille « Admin » : seul un droit club ouvre l'action.
  bool get isAdminOnly => _kind == _Kind.permission;

  /// Cause du refus pour [access], `null` si l'action est permise.
  ManualDenial? denialFor(ClubAccess access) {
    final denial = _rightDenial(access);
    if (denial != null) return denial;
    final hasTeam = access.isTeamCoach || access.teamIds.isNotEmpty;
    return _needsTeam && !hasTeam ? ManualDenial.noTeam : null;
  }

  ManualDenial? _rightDenial(ClubAccess access) {
    final permission = _permission;
    if (permission != null && access.can(permission)) return null;
    return switch (_kind) {
      _Kind.member => null,
      _Kind.permission => ManualDenial.adminOnly,
      _Kind.attendance =>
        access.canViewAttendance ? null : ManualDenial.coachOnly,
      _Kind.coach => access.isTeamCoach ? null : ManualDenial.coachOnly,
      _Kind.coachFlag when !access.isTeamCoach => ManualDenial.coachOnly,
      _Kind.coachFlag =>
        access.coachCan(_flag!) ? null : ManualDenial.closedByClub,
    };
  }
}
