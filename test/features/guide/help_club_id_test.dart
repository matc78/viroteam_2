import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/features/club/providers/club_access_providers.dart';
import 'package:viro_team_v2/features/clubs/providers/user_clubs_provider.dart';
import 'package:viro_team_v2/features/guide/providers/club_guide_providers.dart';
import 'package:viro_team_v2/models/club.dart';
import 'package:viro_team_v2/models/club_access.dart';
import 'package:viro_team_v2/models/club_permission.dart';
import 'package:viro_team_v2/providers/session_provider.dart';

class _Session extends SessionNotifier {
  _Session(this.activeClubId);

  final String? activeClubId;

  @override
  SessionState build() => SessionState(activeClubId: activeClubId);
}

const _player = ClubAccess(permissions: {}, coachTeamIds: [], teamIds: ['t']);
const _coach = ClubAccess(permissions: {}, coachTeamIds: ['t'], teamIds: ['t']);
const _admin = ClubAccess(
  permissions: {ClubPermission.admin},
  coachTeamIds: [],
  teamIds: [],
);

/// Club visé pour des clubs `id → droits` ; [unlicensed] : clubs suivis comme
/// parent seulement.
Future<String?> _helpClub(
  Map<String, ClubAccess> clubs, {
  String? active,
  Set<String> unlicensed = const {},
}) async {
  final container = ProviderContainer(
    overrides: [
      userClubsProvider.overrideWith(
        (ref) async => [
          for (final id in clubs.keys)
            UserClubEntry(
              club: Club(id: id, name: id, sport: 'Football'),
              isLicensed: !unlicensed.contains(id),
            ),
        ],
      ),
      for (final entry in clubs.entries)
        clubAccessProvider(entry.key).overrideWithValue(entry.value),
      sessionProvider.overrideWith(() => _Session(active)),
    ],
  );
  addTearDown(container.dispose);
  container.listen(clubGuideHelpClubIdProvider, (_, _) {});
  await container.read(userClubsProvider.future);
  return container.read(clubGuideHelpClubIdProvider);
}

void main() {
  test('coach ou joueur : pas de guide à rejouer', () async {
    expect(await _helpClub({'c1': _coach, 'c2': _player}), isNull);
  });

  test(
    'coach dans le club actif, admin ailleurs : le club où il est admin',
    () async {
      final clubs = {'c1': _coach, 'c2': _admin, 'c3': _admin};
      expect(await _helpClub(clubs, active: 'c1'), 'c2');
      expect(await _helpClub(clubs, active: 'c3'), 'c3');
    },
  );

  test('club suivi comme parent : ignoré', () async {
    expect(await _helpClub({'c1': _admin}, unlicensed: {'c1'}), isNull);
  });
}
