import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/features/club/providers/club_locker_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_team_showcase_providers.dart';
import 'package:viro_team_v2/features/club/utils/locker_scopes.dart';

/// Liste de périmètres modifiable pendant le test.
class _Scopes extends Notifier<List<LockerScope>> {
  _Scopes(this.initial);

  final List<LockerScope> initial;

  @override
  List<LockerScope> build() => initial;

  void set(List<LockerScope> scopes) => state = scopes;
}

LockerScope _team(String id) => LockerScope(
      id: id,
      kind: LockerScopeKind.playedTeam,
      teamId: id,
      teamName: id,
      showsCard: true,
      showsLineupTrophies: false,
    );

const _club = LockerScope(
  id: '_club',
  kind: LockerScopeKind.club,
  teamName: 'Club',
  showsCard: false,
  showsLineupTrophies: false,
);

void main() {
  late NotifierProvider<_Scopes, List<LockerScope>> scopes;

  ProviderContainer containerWith(List<LockerScope> initial) {
    scopes = NotifierProvider<_Scopes, List<LockerScope>>(
      () => _Scopes(initial),
    );
    final container = ProviderContainer(
      overrides: [
        lockerScopesProvider.overrideWith(
          (ref, _) => AsyncValue.data(ref.watch(scopes)),
        ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('équipes de la bande : périmètres d\'équipe seulement, dans l\'ordre', () {
    final container = containerWith([_team('a'), _team('b'), _club]);
    expect(
      [for (final s in container.read(showcaseScopesProvider('c1'))) s.id],
      ['a', 'b'],
    );
  });

  test('index ramené dans les bornes quand la liste rétrécit', () {
    final container = containerWith([_team('a'), _team('b'), _team('c')]);
    container.listen(showcaseTeamIndexProvider('c1'), (_, _) {});
    container.listen(showcaseScopeProvider('c1'), (_, _) {});
    container.read(showcaseTeamIndexProvider('c1').notifier).select(2);
    expect(container.read(showcaseScopeProvider('c1'))?.id, 'c');

    // Parent qui passe à l'enfant : une seule équipe.
    container.read(scopes.notifier).set([_team('x')]);
    expect(container.read(showcaseTeamIndexProvider('c1')), 0);
    expect(container.read(showcaseScopeProvider('c1'))?.id, 'x');
  });

  test('sans équipe : le périmètre Club, sinon rien', () {
    expect(containerWith([_club]).read(showcaseScopeProvider('c1'))?.id, '_club');
    expect(containerWith(const []).read(showcaseScopeProvider('c1')), isNull);
  });

  test('index hors bornes après rétrécissement : dernière équipe', () {
    final container = ProviderContainer(
      overrides: [
        lockerScopesProvider.overrideWith(
          (ref, _) => AsyncValue.data([_team('a')]),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.listen(showcaseTeamIndexProvider('c1'), (_, _) {});
    container.read(showcaseTeamIndexProvider('c1').notifier).select(5);
    expect(container.read(showcaseTeamIndexProvider('c1')), 0);
    expect(container.read(showcaseScopeProvider('c1'))?.id, 'a');
  });
}
