import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/features/club/utils/coach_permissions.dart';
import 'package:viro_team_v2/features/manual/data/manual_catalog.dart';
import 'package:viro_team_v2/features/manual/models/manual_requirement.dart';
import 'package:viro_team_v2/models/club_access.dart';
import 'package:viro_team_v2/models/club_permission.dart';

ClubAccess _coach({
  Set<ClubPermission> permissions = const {},
  CoachPermissions coachPermissions = CoachPermissions.defaults,
}) => ClubAccess(
  permissions: permissions,
  coachTeamIds: const ['t1'],
  teamIds: const ['t1'],
  coachPermissions: coachPermissions,
);

const _adminWithoutTeam = ClubAccess(
  permissions: {ClubPermission.admin},
  coachTeamIds: [],
  teamIds: [],
);

void main() {
  test('droit club : le droit réel compte, pas l\'étiquette Admin', () {
    const requirement = ManualRequirement.permission(ClubPermission.viewFees);
    expect(requirement.isAdminOnly, isTrue);
    expect(
      requirement.denialFor(_coach(permissions: {ClubPermission.viewFees})),
      isNull,
    );
    expect(requirement.denialFor(_coach()), ManualDenial.adminOnly);
    expect(requirement.denialFor(_adminWithoutTeam), isNull);
  });

  test('capacité de coach fermée par le club', () {
    const requirement = ManualRequirement.coachFlag(
      CoachFlag.canCreateEvents,
      or: ClubPermission.manageEvents,
    );
    final closed = CoachPermissions.defaults.withFlag(
      CoachFlag.canCreateEvents,
      false,
    );
    expect(requirement.isAdminOnly, isFalse);
    expect(requirement.denialFor(_coach()), isNull);
    expect(
      requirement.denialFor(_coach(coachPermissions: closed)),
      ManualDenial.closedByClub,
    );
    expect(
      requirement.denialFor(
        _coach(
          coachPermissions: closed,
          permissions: {ClubPermission.manageEvents},
        ),
      ),
      isNull,
    );
    expect(requirement.denialFor(_adminWithoutTeam), isNull);
  });

  test('action de coach vue par un admin sans équipe', () {
    const coachOnly = ManualRequirement.coach();
    const coachOrTeams = ManualRequirement.coach(
      or: ClubPermission.manageTeams,
    );
    expect(coachOnly.isAdminOnly, isFalse);
    expect(coachOnly.denialFor(_coach()), isNull);
    expect(coachOnly.denialFor(_adminWithoutTeam), ManualDenial.coachOnly);
    expect(coachOrTeams.denialFor(_adminWithoutTeam), isNull);
  });

  // Écrans réels : bascules « Droits de coach » (admin seul), trophées piquants
  // et classement (seulement avec une équipe à soi), Présences.
  test('droits des fiches du catalogue, par profil', () {
    const player = ClubAccess(
      permissions: {},
      coachTeamIds: [],
      teamIds: ['t1'],
    );
    const playingAdmin = ClubAccess(
      permissions: {ClubPermission.admin},
      coachTeamIds: [],
      teamIds: ['t1'],
    );
    final settingsCoach = _coach(
      permissions: {ClubPermission.manageClubSettings},
    );
    ManualDenial? denial(String id, ClubAccess access) => manualCatalog
        .firstWhere((entry) => entry.id == id)
        .requirement
        .denialFor(access);

    expect(denial('coach_rights', settingsCoach), ManualDenial.adminOnly);
    expect(denial('club_look', settingsCoach), isNull);
    expect(denial('coach_rights', _adminWithoutTeam), isNull);
    expect(denial('spicy_trophies', _adminWithoutTeam), ManualDenial.noTeam);
    expect(denial('spicy_trophies', playingAdmin), isNull);
    expect(denial('spicy_trophies', _coach()), isNull);
    expect(denial('spicy_trophies', player), ManualDenial.coachOnly);
    expect(denial('standings', _adminWithoutTeam), ManualDenial.noTeam);
    expect(denial('standings', player), isNull);
    expect(denial('attendance', player), ManualDenial.coachOnly);
    expect(denial('attendance', _coach()), isNull);
    expect(denial('create_event', player), ManualDenial.coachOnly);
    for (final id in ['planning_views', 'calendar_sync', 'trophies', 'chats']) {
      expect(denial(id, player), isNull, reason: id);
    }
  });
}
