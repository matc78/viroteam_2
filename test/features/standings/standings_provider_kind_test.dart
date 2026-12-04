import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/features/standings/providers/standings_providers.dart';
import 'package:viro_team_v2/models/team_federation.dart';
import 'package:viro_team_v2/services/federation/federation_provider.dart';

const _team = (clubId: 'club1', teamId: 'team1');

ProviderContainer _container(PoolStandings? standings) {
  final container = ProviderContainer(
    overrides: [
      // Admin hors effectif : aucune équipe suivie, donc aucune entrée.
      standingsEntryProvider.overrideWith((ref, team) => null),
      teamStandingsProvider.overrideWith(
        (ref, team) => Stream.value(standings),
      ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('PoolStandings.fromMap lit le fournisseur, FFVB par défaut', () {
    expect(
      PoolStandings.fromMap({'provider': 'ffhb', 'rows': []})!.provider,
      FederationProvider.ffhb,
    );
    expect(
      PoolStandings.fromMap({'rows': []})!.provider,
      FederationProvider.ffvb,
    );
    expect(
      PoolStandings.fromMap({'provider': 'inconnu', 'rows': []})!.provider,
      FederationProvider.ffvb,
    );
  });

  test(
    'standingsProviderKindProvider lit le fournisseur du classement sans entrée suivie',
    () async {
      final container = _container(
        const PoolStandings(
          rows: [],
          myTeamKey: 'a',
          provider: FederationProvider.ffhb,
        ),
      );
      // Maintient le flux vivant le temps de la lecture.
      final subscription = container.listen(
        teamStandingsProvider(_team),
        (_, _) {},
      );
      addTearDown(subscription.close);
      await container.read(teamStandingsProvider(_team).future);
      expect(
        container.read(standingsProviderKindProvider(_team)),
        FederationProvider.ffhb,
      );
    },
  );

  test('standingsProviderKindProvider retombe sur FFVB sans classement', () {
    final container = _container(null);
    expect(
      container.read(standingsProviderKindProvider(_team)),
      FederationProvider.ffvb,
    );
  });
}
