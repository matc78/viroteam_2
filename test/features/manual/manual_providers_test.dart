import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/chat/providers/chat_messaging_live_provider.dart';
import 'package:viro_team_v2/features/club/providers/club_access_providers.dart';
import 'package:viro_team_v2/features/club/utils/coach_permissions.dart';
import 'package:viro_team_v2/features/clubs/providers/user_clubs_provider.dart';
import 'package:viro_team_v2/features/manual/data/manual_catalog.dart';
import 'package:viro_team_v2/features/manual/models/manual_entry.dart';
import 'package:viro_team_v2/features/manual/models/manual_requirement.dart';
import 'package:viro_team_v2/features/manual/providers/manual_providers.dart';
import 'package:viro_team_v2/models/club.dart';
import 'package:viro_team_v2/models/club_access.dart';
import 'package:viro_team_v2/models/club_permission.dart';

import 'manual_test_app.dart';

Set<String> _ids({bool chatLive = true, String? sport = 'Volley-ball'}) => {
  for (final entry in manualCatalog)
    if (isManualEntryVisible(entry, chatLive: chatLive, sport: sport)) entry.id,
};

void main() {
  test('messagerie coupée : ni discussions ni canaux, annonces gardées', () {
    final ids = _ids(chatLive: false);
    expect(ids, isNot(contains('chats')));
    expect(ids, isNot(contains('create_channel')));
    expect(ids, contains('publish_announcement'));
  });

  test('fiches fédé et compo selon le sport', () {
    expect(_ids(), containsAll(['federation_link', 'standings']));
    final football = _ids(sport: 'Football');
    expect(football, isNot(contains('federation_link')));
    expect(football, isNot(contains('standings')));
    expect(football, contains('match_lineup'));
  });

  test('club pas encore chargé ou sans sport : le reste s\'affiche', () {
    for (final sport in [null, '']) {
      final ids = _ids(sport: sport);
      expect(ids, isNot(contains('federation_link')));
      expect(ids, isNot(contains('match_lineup')));
      expect(ids, isNot(contains('saved_lineups')));
      expect(ids, contains('create_event'));
      expect(ids, contains('prepare_session'));
    }
  });

  group('à la une', () {
    final all = manualCatalog;
    final day = DateTime(2026, 12, 22);

    test('stable dans la journée, tourne le lendemain', () {
      final today = pickFeaturedEntry(all, day)!.id;
      expect(pickFeaturedEntry(all, DateTime(2026, 12, 22, 23))!.id, today);
      final tomorrow = pickFeaturedEntry(all, DateTime(2026, 12, 23))!.id;
      final next =
          (manualFeaturedIds.indexOf(today) + 1) % manualFeaturedIds.length;
      expect(tomorrow, manualFeaturedIds[next]);
    });

    test('choix du jour masqué : la suivante, en bouclant', () {
      for (var i = 0; i < manualFeaturedIds.length; i++) {
        final date = DateTime(2026, 1, 1 + i);
        final hidden = pickFeaturedEntry(all, date)!.id;
        final rest = [
          for (final entry in all)
            if (entry.id != hidden) entry,
        ];
        expect(
          pickFeaturedEntry(rest, date)!.id,
          manualFeaturedIds[(i + 1) % manualFeaturedIds.length],
        );
      }
    });

    test('aucune fiche de la sélection : rien', () {
      expect(pickFeaturedEntry(const [], day), isNull);
    });
  });

  group('plusieurs clubs', () {
    Future<ProviderContainer> container(
      Map<String, ClubAccess> clubs, {
      Map<String, String> sports = const {},
    }) async {
      final container = ProviderContainer(
        overrides: [
          ...manualClubOverrides(clubs, sports: sports),
          chatMessagingLiveProvider.overrideWithValue(true),
        ],
      );
      addTearDown(container.dispose);
      container.listen(manualClubsProvider, (_, _) {});
      await container.read(userClubsProvider.future);
      return container;
    }

    ManualEntry entry(String id) => manualCatalog.firstWhere((e) => e.id == id);

    test('fiche fédé : seulement les clubs dont le sport a une fédé', () async {
      final it = await container(
        {'foot': manualAdmin, 'volley': manualAdmin},
        sports: {'foot': 'Football', 'volley': 'Volley-ball'},
      );
      final link = entry('federation_link');
      expect(it.read(manualEntriesProvider), contains(link));
      expect(
        [for (final c in it.read(manualEntryAccessProvider(link)).clubs) c.id],
        ['volley'],
      );
    });

    test('refus : la cause la plus proche d\'un accès', () async {
      final it = await container({
        'joueur': manualPlayer,
        'coach': ClubAccess(
          permissions: const {},
          coachTeamIds: const ['t1'],
          teamIds: const ['t1'],
          coachPermissions: CoachPermissions.defaults.withFlag(
            CoachFlag.canCreateEvents,
            false,
          ),
        ),
      });
      final access = it.read(manualEntryAccessProvider(entry('create_event')));
      expect(access.clubs, isEmpty);
      expect(access.denial, ManualDenial.closedByClub);
    });

    test('page ouverte dès un club encadré', () async {
      final player = await container({'c1': manualPlayer});
      expect(player.read(canOpenManualProvider), isFalse);
      final both = await container({'c1': manualPlayer, 'c2': manualCoach});
      expect(both.read(canOpenManualProvider), isTrue);
    });

    test('droits d\'un club en cours de lecture : chargement', () async {
      final it = ProviderContainer(
        overrides: [
          firestoreAuthReadyProvider.overrideWith((ref) => Stream.value(null)),
          viroUserProvider.overrideWith((ref) => Stream.value(null)),
          userClubsProvider.overrideWith(
            (ref) async => const [
              UserClubEntry(
                club: Club(id: 'c1', name: 'c1', sport: 'Football'),
                isLicensed: true,
              ),
            ],
          ),
          clubAccessProvider('c1').overrideWithValue(ClubAccess.none),
          clubAccessLoadingProvider('c1').overrideWithValue(true),
        ],
      );
      addTearDown(it.dispose);
      it.listen(manualLoadingProvider, (_, _) {});
      expect(it.read(manualLoadingProvider), isTrue);
      await it.read(userClubsProvider.future);
      await Future<void>.delayed(Duration.zero);
      expect(it.read(manualLoadingProvider), isTrue);
    });
  });
}
