import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/features/club/utils/locker_scopes.dart';
import 'package:viro_team_v2/models/club_access.dart';
import 'package:viro_team_v2/models/club_permission.dart';
import 'package:viro_team_v2/models/club_team.dart';

void main() {
  ClubTeam team(String id, {List<String> players = const []}) => ClubTeam(
        id: id,
        clubId: 'c',
        name: 'Équipe $id',
        playerIds: players,
      );

  ClubAccess access({
    Set<ClubPermission> permissions = const {},
    List<String> coach = const [],
  }) => ClubAccess(
        permissions: permissions,
        coachTeamIds: coach,
        teamIds: const [],
      );

  List<LockerScope> build(
    List<ClubTeam> teams,
    ClubAccess acc, {
    String? me = 'me',
    bool child = false,
  }) => buildLockerScopes(
        teams: teams,
        memberId: me,
        access: acc,
        childView: child,
      );

  test('joueur pur : une puce équipe, showsCard', () {
    final scopes = build([
      team('a', players: ['me']),
      team('b'),
    ], access());
    expect(scopes.map((s) => s.id), ['a']);
    expect(scopes.single.kind, LockerScopeKind.playedTeam);
    expect(scopes.single.showsCard, isTrue);
    expect(scopes.single.showsLineupTrophies, isFalse);
  });

  test('joueur-coach même équipe : une seule puce coachedTeam avec carte', () {
    final scopes = build([
      team('a', players: ['me']),
    ], access(coach: ['a']));
    expect(scopes, hasLength(1));
    expect(scopes.single.kind, LockerScopeKind.coachedTeam);
    expect(scopes.single.showsCard, isTrue);
    expect(scopes.single.showsLineupTrophies, isTrue);
  });

  test('admin seul : une puce club, pas de carte', () {
    final scopes = build([team('a')], access(permissions: {ClubPermission.admin}));
    expect(scopes, hasLength(1));
    expect(scopes.single.kind, LockerScopeKind.club);
    expect(scopes.single.showsCard, isFalse);
    expect(scopes.single.showsLineupTrophies, isTrue);
  });

  test('gestionnaire membres sans admin : club sans trophées compo', () {
    final scopes = build(
      [team('a')],
      access(permissions: {ClubPermission.manageMembers}),
    );
    expect(scopes.single.kind, LockerScopeKind.club);
    expect(scopes.single.showsLineupTrophies, isFalse);
  });

  test('aucune équipe ni droit : liste vide', () {
    expect(build([team('a')], access()), isEmpty);
  });

  test('ordre : jouées, coachées, club', () {
    final scopes = build(
      [team('a'), team('b', players: ['me']), team('c')],
      access(permissions: {ClubPermission.admin}, coach: ['a']),
    );
    expect(scopes.map((s) => s.id), ['b', 'a', '_club']);
  });

  test('vue enfant : équipes de l\'enfant seulement, jamais showsLineupTrophies',
      () {
    final scopes = build(
      [
        team('a', players: ['kid']),
        team('b', players: ['me']),
      ],
      access(permissions: {ClubPermission.admin}, coach: ['a']),
      me: 'kid',
      child: true,
    );
    expect(scopes.map((s) => s.id), ['a']);
    expect(scopes.single.kind, LockerScopeKind.playedTeam);
    expect(scopes.single.showsCard, isTrue);
    expect(scopes.single.showsLineupTrophies, isFalse);
  });
}
