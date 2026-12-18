import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/features/club/utils/club_menu_sections.dart';
import 'package:viro_team_v2/models/club_access.dart';
import 'package:viro_team_v2/models/club_member.dart';
import 'package:viro_team_v2/models/club_permission.dart';

ClubMember _member({
  Set<ClubPermission> permissions = const {},
  List<String> coachTeamIds = const [],
  List<String> teamIds = const [],
}) => ClubMember(
  memberId: 'm1',
  status: 'active',
  permissions: permissions,
  coachTeamIds: coachTeamIds,
  teamIds: teamIds,
);

ClubAccess _access(ClubMember member) => ClubAccess.of(member: member, club: null);

List<ClubMenuSection> _build(
  ClubMember? member, {
  bool season = true,
  bool guardianOnly = false,
  ClubMenuBadges badges = const ClubMenuBadges(),
  bool under15 = true,
}) => buildClubMenuSections(
  access: member == null ? ClubAccess.none : _access(member),
  member: member,
  hasActiveSeason: season,
  guardianOnly: guardianOnly,
  badges: badges,
  hasUnder15Team: under15,
);

List<ClubMenuAction> _actions(ClubMenuSection section) =>
    section.entries.map((e) => e.action).toList();

void main() {
  test('joueur pur : Moi seulement', () {
    final sections = _build(_member(teamIds: ['t1']));
    expect(sections, hasLength(1));
    expect(_actions(sections.single), [
      ClubMenuAction.planning,
      ClubMenuAction.myTeams,
      ClubMenuAction.locker,
      ClubMenuAction.announcements,
      ClubMenuAction.myFee,
      ClubMenuAction.myParents,
    ]);
  });

  test('sans saison active, pas de cotisation ; sans équipe U15, pas de parent',
      () {
    final sections = _build(_member(), season: false, under15: false);
    expect(_actions(sections.single), [
      ClubMenuAction.planning,
      ClubMenuAction.myTeams,
      ClubMenuAction.locker,
      ClubMenuAction.announcements,
    ]);
  });

  test('coach sans droit : Moi + Coach, sans Mon parent', () {
    final sections = _build(_member(coachTeamIds: ['t1'], teamIds: ['t1']));
    expect(sections, hasLength(2));
    expect(_actions(sections.first), isNot(contains(ClubMenuAction.myParents)));
    expect(_actions(sections.last), [
      ClubMenuAction.members,
      ClubMenuAction.attendance,
    ]);
  });

  test('admin : Club complet avec badge membres 3', () {
    final sections = _build(
      _member(permissions: {ClubPermission.admin}),
      badges: const ClubMenuBadges(pendingMembers: 3),
    );
    expect(sections, hasLength(2));
    final club = sections.last;
    expect(_actions(club), [
      ClubMenuAction.members,
      ClubMenuAction.activity,
      ClubMenuAction.attendance,
      ClubMenuAction.fees,
      ClubMenuAction.appearance,
      ClubMenuAction.locations,
      ClubMenuAction.equipment,
      ClubMenuAction.settings,
    ]);
    expect(club.entries.first.badgeCount, 3);
  });

  test('coach et responsable membres : Membres et Présences dans Club', () {
    final sections = _build(
      _member(
        permissions: {ClubPermission.manageMembers},
        coachTeamIds: ['t1'],
      ),
    );
    expect(sections, hasLength(2));
    expect(_actions(sections.last), [
      ClubMenuAction.members,
      ClubMenuAction.attendance,
    ]);
  });

  test('droit unique : seule sa porte apparaît', () {
    final sections = _build(
      _member(permissions: {ClubPermission.viewFees}),
    );
    expect(_actions(sections.last), [ClubMenuAction.fees]);
  });

  test('parent sans fiche : Moi réduit', () {
    final sections = _build(null, guardianOnly: true);
    expect(sections, hasLength(1));
    expect(_actions(sections.single), [
      ClubMenuAction.planning,
      ClubMenuAction.locker,
      ClubMenuAction.announcements,
      ClubMenuAction.myFee,
    ]);
  });

  test('sans fiche ni parent : aucun menu', () {
    expect(_build(null), isEmpty);
  });

  test('pastilles : avis de planning et cotisation due', () {
    final sections = _build(
      _member(),
      badges: const ClubMenuBadges(planningNotices: 2, feeDue: true),
    );
    final entries = sections.single.entries;
    expect(entries.firstWhere((e) => e.action == ClubMenuAction.planning).badgeCount, 2);
    expect(entries.firstWhere((e) => e.action == ClubMenuAction.myFee).badgeCount, 1);
  });

  test('aucune entrée dupliquée', () {
    final sections = _build(
      _member(
        permissions: {ClubPermission.admin},
        coachTeamIds: ['t1'],
        teamIds: ['t1'],
      ),
    );
    final all = sections.expand(_actions).toList();
    expect(all.toSet().length, all.length);
  });
}
