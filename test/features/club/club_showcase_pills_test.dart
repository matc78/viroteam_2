import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/features/club/utils/club_showcase_pills.dart';
import 'package:viro_team_v2/models/club_member.dart';
import 'package:viro_team_v2/models/club_permission.dart';
import 'package:viro_team_v2/models/club_team.dart';
import 'package:viro_team_v2/widgets/common/viro_role_badge.dart';

const _teams = [
  ClubTeam(id: 'sm', clubId: 'c1', name: 'Seniors M'),
  ClubTeam(id: 'u11', clubId: 'c1', name: 'U11 M'),
];

List<String> _labels(List pills) => [
  for (final pill in pills) '${(pill.role as ViroRole).name}:${pill.teamName}',
];

void main() {
  test('admin, coach puis joueur par équipe, dans l’ordre des équipes, et '
      'Parent en dernier', () {
    const member = ClubMember(
      memberId: 'u1',
      status: 'active',
      permissions: {ClubPermission.admin},
      coachTeamIds: ['u11'],
      teamIds: ['u11', 'sm'],
    );
    final pills = buildClubShowcasePills(
      member: member,
      teams: _teams,
      isParent: true,
    );
    expect(_labels(pills), [
      'admin:null',
      'coach:U11 M',
      'player:Seniors M',
      'parent:null',
    ]);
  });

  test('fiche sans droit admin ni équipe : Membre', () {
    final pills = buildClubShowcasePills(
      member: const ClubMember(memberId: 'u1', status: 'active'),
      teams: _teams,
      isParent: false,
    );
    expect(_labels(pills), ['member:null']);
  });

  test('parent sans fiche : Parent seul', () {
    final pills = buildClubShowcasePills(
      member: null,
      teams: _teams,
      isParent: true,
    );
    expect(_labels(pills), ['parent:null']);
  });
}
