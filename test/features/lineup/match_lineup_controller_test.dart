import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/features/lineup/providers/match_lineup_providers.dart';
import 'package:viro_team_v2/features/training/providers/training_providers.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/match_lineup.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/services/lineup/lineup_formations.dart';
import 'package:viro_team_v2/services/lineup/lineup_logic.dart';
import 'package:viro_team_v2/services/lineup/match_lineup_service.dart';

/// Faux service en mémoire pour les tests du contrôleur de compo.
class FakeMatchLineupService implements MatchLineupApi {
  FakeMatchLineupService({
    MatchLineup? initialMatch,
    bool holdFirstMatchEmission = false,
  }) : _match = initialMatch {
    _matchController = StreamController<MatchLineup?>.broadcast();
    if (holdFirstMatchEmission) {
      _firstEmissionGate = Completer<void>();
    }
  }

  /// Ma proposition (coach1).
  MatchLineup? _match;
  late final StreamController<MatchLineup?> _matchController;
  Completer<void>? _firstEmissionGate;
  final List<SavedLineup> saved = [];

  /// Propositions des collègues (jamais modifiées par le contrôleur).
  final List<MatchLineup> colleagues = [];

  /// Derniers slots passés à [submitProposal].
  LineupSlots? lastValidatedSlots;

  List<MatchLineup> _proposals() => [?_match, ...colleagues];

  /// Libère la première émission de [watchProposals] (si retenue).
  void releaseFirstMatchEmission() {
    final gate = _firstEmissionGate;
    if (gate != null && !gate.isCompleted) {
      gate.complete();
    }
  }

  /// Émet une nouvelle compo de match (après la valeur initiale du stream).
  void emitMatch(MatchLineup? match) {
    _match = match;
    _matchController.add(match);
  }

  @override
  Stream<List<SavedLineup>> watchSaved({
    required String clubId,
    required String teamId,
  }) => Stream.value(List.unmodifiable(saved));

  @override
  Future<SavedLineup?> findByNameKey({
    required String clubId,
    required String teamId,
    required String nameKey,
  }) async {
    for (final lineup in saved) {
      if (lineup.nameKey == nameKey) return lineup;
    }
    return null;
  }

  @override
  Future<SaveLineupResult> saveNamed({
    required String clubId,
    required String teamId,
    required String uid,
    required String name,
    required LineupSlots slots,
  }) async {
    final key = lineupNameKey(name);
    final index = saved.indexWhere((lineup) => lineup.nameKey == key);
    if (index >= 0) {
      saved[index] = SavedLineup(
        id: saved[index].id,
        name: name.trim(),
        nameKey: key,
        slots: slots,
      );
      return SaveLineupResult.updated;
    }
    saved.add(
      SavedLineup(
        id: 'saved-${saved.length + 1}',
        name: name.trim(),
        nameKey: key,
        slots: slots,
      ),
    );
    return SaveLineupResult.created;
  }

  @override
  Future<void> deleteSaved({
    required String clubId,
    required String teamId,
    required String lineupId,
  }) async {
    saved.removeWhere((lineup) => lineup.id == lineupId);
  }

  @override
  Stream<List<MatchLineup>> watchProposals({
    required String clubId,
    required String eventId,
    required String teamId,
  }) async* {
    final gate = _firstEmissionGate;
    if (gate != null) {
      await gate.future;
    }
    yield _proposals();
    yield* _matchController.stream.map((_) => _proposals());
  }

  @override
  Future<void> submitProposal({
    required String clubId,
    required String eventId,
    required String teamId,
    required String uid,
    required LineupSlots slots,
    String? sourceLineupId,
    String? sourceLineupName,
  }) async {
    lastValidatedSlots = slots;
    _match = MatchLineup(
      coachUid: uid,
      slots: slots,
      sourceLineupId: sourceLineupId,
      sourceLineupName: sourceLineupName,
    );
    _matchController.add(_match);
  }

  /// Ferme le contrôleur de stream.
  Future<void> dispose() => _matchController.close();
}

ClubEvent _event({
  Map<String, String> rsvp = const {'a': 'yes', 'b': 'maybe', 'd': 'no'},
}) => ClubEvent(
  id: 'event1',
  clubId: 'club1',
  type: EventTypes.match,
  title: 'Match',
  date: DateTime(2026, 12, 9),
  teamIds: const ['team1'],
  teamMemberIds: const ['a', 'b', 'c', 'd'],
  rsvp: rsvp,
);

const _args = (clubId: 'club1', eventId: 'event1', teamId: 'team1');

void main() {
  late FakeMatchLineupService fake;
  late StreamController<ClubEvent?> eventController;
  late ProviderContainer container;
  late ProviderSubscription<MatchLineupState> subscription;

  MatchLineupController controller() =>
      container.read(matchLineupControllerProvider(_args).notifier);

  MatchLineupState state() =>
      container.read(matchLineupControllerProvider(_args));

  /// Attend l'événement et la première valeur de compo (garde le provider vivant).
  Future<void> warmUp() async {
    await container.read(
      matchLineupEventProvider((clubId: 'club1', eventId: 'event1')).future,
    );
    await container.read(matchLineupProposalsProvider(_args).future);
  }

  setUp(() {
    fake = FakeMatchLineupService();
    eventController = StreamController<ClubEvent?>.broadcast();
    ClubEvent? currentEvent = _event();
    container = ProviderContainer(
      overrides: [
        matchLineupServiceProvider.overrideWithValue(fake),
        trainingAuthUidProvider.overrideWithValue('coach1'),
        matchLineupEventProvider.overrideWith((ref, args) async* {
          yield currentEvent;
          await for (final next in eventController.stream) {
            currentEvent = next;
            yield next;
          }
        }),
      ],
    );
    // Empêche l'autoDispose entre les lectures du test.
    subscription = container.listen(
      matchLineupControllerProvider(_args),
      (_, _) {},
      fireImmediately: true,
    );
  });

  tearDown(() async {
    subscription.close();
    container.dispose();
    await eventController.close();
    await fake.dispose();
  });

  test('tap banc puis tap zone → placé', () async {
    await warmUp();

    controller().tapPlayer('a');
    expect(state().selectedId, 'a');
    controller().tapSpot(const ZoneSpot(4));
    expect(state().slots, const LineupSlots(zones: {4: 'a'}));
    expect(state().selectedId, isNull);
    expect(state().dirty, isTrue);
  });

  test('tap sur le même joueur → désélection', () async {
    await warmUp();

    controller().tapPlayer('a');
    expect(state().selectedId, 'a');
    controller().tapPlayer('a');
    expect(state().selectedId, isNull);
  });

  test('tap sur un absent du banc → pas de sélection', () async {
    await warmUp();

    controller().tapPlayer('d');
    expect(state().selectedId, isNull);
    expect(state().slots, LineupSlots.empty);
  });

  test(
    'load d\'une compo contenant un non convoqué → emptied == 1 et source',
    () async {
      await warmUp();

      final saved = SavedLineup(
        id: 's1',
        name: 'Six de base',
        nameKey: 'six de base',
        slots: const LineupSlots(zones: {4: 'a', 3: 'z'}),
      );
      final emptied = controller().load(saved, _event());
      expect(emptied, 1);
      expect(state().slots, const LineupSlots(zones: {4: 'a'}));
      expect(state().sourceLineupName, 'Six de base');
      expect(state().sourceLineupId, 's1');
      expect(state().dirty, isTrue);
    },
  );

  test('submit() avec 0 joueur soumet LineupSlots.empty', () async {
    await warmUp();

    await controller().submit();
    expect(fake.lastValidatedSlots, LineupSlots.empty);
    expect(state().dirty, isFalse);
  });

  test(
    'RSVP d\'un titulaire qui passe à no laisse le joueur en place',
    () async {
      await warmUp();

      controller().tapPlayer('a');
      controller().tapSpot(const ZoneSpot(1));
      expect(state().slots.zones[1], 'a');

      eventController.add(_event(rsvp: const {'a': 'no', 'b': 'maybe'}));
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(state().slots.zones[1], 'a');
      controller().tapPlayer('a');
      expect(state().selectedId, 'a');
    },
  );

  test('réouverture : ma proposition soumise → slots et source', () async {
    subscription.close();
    container.dispose();
    await fake.dispose();

    const validated = MatchLineup(
      coachUid: 'coach1',
      slots: LineupSlots(zones: {4: 'a', 3: 'b'}, liberoId: 'c'),
      sourceLineupId: 's1',
      sourceLineupName: 'Six de base',
    );
    fake = FakeMatchLineupService(initialMatch: validated);
    eventController = StreamController<ClubEvent?>.broadcast();
    ClubEvent? currentEvent = _event();
    container = ProviderContainer(
      overrides: [
        matchLineupServiceProvider.overrideWithValue(fake),
        trainingAuthUidProvider.overrideWithValue('coach1'),
        matchLineupEventProvider.overrideWith((ref, args) async* {
          yield currentEvent;
          await for (final next in eventController.stream) {
            currentEvent = next;
            yield next;
          }
        }),
      ],
    );
    subscription = container.listen(
      matchLineupControllerProvider(_args),
      (_, _) {},
      fireImmediately: true,
    );

    await warmUp();

    expect(state().slots, validated.slots);
    expect(state().sourceLineupId, 's1');
    expect(state().sourceLineupName, 'Six de base');
    expect(state().dirty, isFalse);
  });

  test('réouverture : propositions déjà chargées avant le contrôleur → '
      'restaurée sans erreur (ordre de l’écran)', () async {
    subscription.close();
    container.dispose();
    await fake.dispose();

    const validated = MatchLineup(
      coachUid: 'coach1',
      slots: LineupSlots(zones: {4: 'a', 3: 'b'}, liberoId: 'c'),
      sourceLineupId: 's1',
      sourceLineupName: 'Six de base',
    );
    fake = FakeMatchLineupService(initialMatch: validated);
    eventController = StreamController<ClubEvent?>.broadcast();
    container = ProviderContainer(
      overrides: [
        matchLineupServiceProvider.overrideWithValue(fake),
        trainingAuthUidProvider.overrideWithValue('coach1'),
        matchLineupEventProvider.overrideWith(
          (ref, args) => Stream.value(_event()),
        ),
      ],
    );
    // L'écran attend la 1ʳᵉ valeur de la compo validée, puis lit le
    // contrôleur : le listener ne doit pas lire `state` pendant build().
    final validatedSub = container.listen(
      matchLineupProposalsProvider(_args),
      (_, _) {},
    );
    final eventSub = container.listen(
      matchLineupEventProvider((clubId: 'club1', eventId: 'event1')),
      (_, _) {},
    );
    await warmUp();
    subscription = container.listen(
      matchLineupControllerProvider(_args),
      (_, _) {},
      fireImmediately: true,
    );

    expect(state().slots, validated.slots);
    expect(state().sourceLineupName, 'Six de base');
    expect(state().dirty, isFalse);
    validatedSub.close();
    eventSub.close();
  });

  test('placements avant la 1ʳᵉ émission de watchMatch → conservés', () async {
    subscription.close();
    container.dispose();
    await fake.dispose();

    fake = FakeMatchLineupService(
      initialMatch: const MatchLineup(
        coachUid: 'coach1',
        slots: LineupSlots(zones: {1: 'b'}),
        sourceLineupName: 'Ancienne',
      ),
      holdFirstMatchEmission: true,
    );
    eventController = StreamController<ClubEvent?>.broadcast();
    ClubEvent? currentEvent = _event();
    container = ProviderContainer(
      overrides: [
        matchLineupServiceProvider.overrideWithValue(fake),
        trainingAuthUidProvider.overrideWithValue('coach1'),
        matchLineupEventProvider.overrideWith((ref, args) async* {
          yield currentEvent;
          await for (final next in eventController.stream) {
            currentEvent = next;
            yield next;
          }
        }),
      ],
    );
    subscription = container.listen(
      matchLineupControllerProvider(_args),
      (_, _) {},
      fireImmediately: true,
    );

    await container.read(
      matchLineupEventProvider((clubId: 'club1', eventId: 'event1')).future,
    );

    controller().tapPlayer('a');
    controller().tapSpot(const ZoneSpot(4));
    expect(state().slots, const LineupSlots(zones: {4: 'a'}));
    expect(state().dirty, isTrue);

    fake.releaseFirstMatchEmission();
    await container.read(matchLineupProposalsProvider(_args).future);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    expect(state().slots, const LineupSlots(zones: {4: 'a'}));
    expect(state().sourceLineupName, isNull);
    expect(state().dirty, isTrue);
  });

  test('ré-émission des propositions après submit() → état inchangé', () async {
    await warmUp();

    controller().tapPlayer('a');
    controller().tapSpot(const ZoneSpot(4));
    final beforeValidate = state().slots;

    await controller().submit();
    expect(state().dirty, isFalse);
    expect(state().slots, beforeValidate);

    // validateMatch du faux ré-émet la compo ; une 2ᵉ émission ne doit
    // pas réinitialiser ni altérer les slots / dirty.
    fake.emitMatch(
      const MatchLineup(
        coachUid: 'coach1',
        slots: LineupSlots(zones: {1: 'b'}),
        sourceLineupName: 'Autre',
      ),
    );
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    expect(state().slots, beforeValidate);
    expect(state().dirty, isFalse);
    expect(state().sourceLineupName, isNull);
  });

  test('onglet d’un collègue puis retour : ma compo est intacte', () async {
    await warmUp();
    controller().tapPlayer('a');
    controller().tapSpot(const ZoneSpot(4));
    controller().tapPlayer('b');

    controller().showCoach('coach2', isMe: false);
    expect(state().viewedCoachUid, 'coach2');
    expect(state().selectedId, isNull);

    controller().showCoach('coach1', isMe: true);
    expect(state().viewedCoachUid, isNull);
    expect(state().slots, const LineupSlots(zones: {4: 'a'}));
    expect(state().dirty, isTrue);
  });

  test('reprendre la compo d’un collègue : non convoqués écartés, mon onglet, '
      'modifiée et non soumise', () async {
    await warmUp();
    controller().showCoach('coach2', isMe: false);

    final emptied = controller().adopt(
      const MatchLineup(
        coachUid: 'coach2',
        slots: LineupSlots(zones: {4: 'a', 3: 'z'}, liberoId: 'c'),
        sourceLineupId: 's2',
        sourceLineupName: 'Bloc haut',
      ),
      _event(),
    );

    expect(emptied, 1);
    expect(state().slots, const LineupSlots(zones: {4: 'a'}, liberoId: 'c'));
    expect(state().viewedCoachUid, isNull);
    expect(state().dirty, isTrue);
    expect(state().sourceLineupName, 'Bloc haut');
    expect(fake.lastValidatedSlots, isNull);
  });

  test('les propositions des collègues ne touchent pas à ma compo', () async {
    subscription.close();
    container.dispose();
    await fake.dispose();

    fake = FakeMatchLineupService()
      ..colleagues.add(
        const MatchLineup(
          coachUid: 'coach2',
          slots: LineupSlots(zones: {1: 'b'}),
        ),
      );
    eventController = StreamController<ClubEvent?>.broadcast();
    container = ProviderContainer(
      overrides: [
        matchLineupServiceProvider.overrideWithValue(fake),
        trainingAuthUidProvider.overrideWithValue('coach1'),
        matchLineupEventProvider.overrideWith(
          (ref, args) => Stream.value(_event()),
        ),
      ],
    );
    subscription = container.listen(
      matchLineupControllerProvider(_args),
      (_, _) {},
      fireImmediately: true,
    );
    await warmUp();

    expect(state().slots, LineupSlots.empty);
    expect(state().dirty, isFalse);
  });

  group('échanges au tap', () {
    Future<void> placeAB() async {
      await warmUp();
      controller().tapPlayer('a');
      controller().tapSpot(const ZoneSpot(4));
      controller().tapPlayer('b');
      controller().tapSpot(const ZoneSpot(3));
    }

    test(
      'titulaire puis autre titulaire → ils échangent leurs places',
      () async {
        await placeAB();
        controller().tapPlayer('a');
        controller().tapPlayer('b');
        expect(state().slots, const LineupSlots(zones: {4: 'b', 3: 'a'}));
        expect(state().selectedId, isNull);
      },
    );

    test(
      'remplaçant puis titulaire → le remplaçant entre, le titulaire sort',
      () async {
        await placeAB();
        controller().tapPlayer('c');
        controller().tapPlayer('a');
        expect(state().slots, const LineupSlots(zones: {4: 'c', 3: 'b'}));
        expect(state().selectedId, isNull);
      },
    );

    test('titulaire puis remplaçant → même échange', () async {
      await placeAB();
      controller().tapPlayer('a');
      controller().tapPlayer('c');
      expect(state().slots, const LineupSlots(zones: {4: 'c', 3: 'b'}));
    });

    test('titulaire puis absent du banc → rien ne bouge', () async {
      await placeAB();
      controller().tapPlayer('a');
      controller().tapPlayer('d');
      expect(state().slots, const LineupSlots(zones: {4: 'a', 3: 'b'}));
      expect(state().selectedId, 'a');
    });

    test('remplaçant puis autre remplaçant → la sélection change', () async {
      await warmUp();
      controller().tapPlayer('b');
      controller().tapPlayer('c');
      expect(state().selectedId, 'c');
      expect(state().slots, LineupSlots.empty);
    });

    test('remettre le titulaire sélectionné sur le banc', () async {
      await placeAB();
      controller().tapPlayer('a');
      controller().benchSelected();
      expect(state().slots, const LineupSlots(zones: {3: 'b'}));
      expect(state().selectedId, isNull);
      expect(state().dirty, isTrue);
    });
  });

  group('formations et banc en tiroir', () {
    LineupFormation formation(String id) =>
        resolveLineupFormation(LineupSport.football, id)!;

    test('changer de formation garde les numéros de case', () async {
      await warmUp();
      controller().drop('a', const ZoneSpot(1));
      controller().drop('b', const ZoneSpot(10));
      final benched = controller().setFormation(formation('foot11_442'));
      expect(benched, 0);
      expect(
        state().slots,
        const LineupSlots(zones: {1: 'a', 10: 'b'}, formationId: 'foot11_442'),
      );
      expect(state().dirty, isTrue);
    });

    test('passer au foot à 8 renvoie au banc les cases disparues', () async {
      await warmUp();
      controller().drop('a', const ZoneSpot(2));
      controller().drop('b', const ZoneSpot(11));
      final benched = controller().setFormation(formation('foot8_331'));
      expect(benched, 1);
      expect(
        state().slots,
        const LineupSlots(zones: {2: 'a'}, formationId: 'foot8_331'),
      );
    });

    test('titulaire déposé sur un remplaçant : échange', () async {
      await warmUp();
      controller().drop('a', const ZoneSpot(7));
      controller().swapWithStarter('c', 'a');
      expect(state().slots, const LineupSlots(zones: {7: 'c'}));
    });

    test('échange refusé avec un absent du banc', () async {
      await warmUp();
      controller().drop('a', const ZoneSpot(7));
      controller().swapWithStarter('d', 'a');
      expect(state().slots, const LineupSlots(zones: {7: 'a'}));
    });

    test('effacer garde la formation', () async {
      await warmUp();
      controller().setFormation(formation('foot11_352'));
      controller().drop('a', const ZoneSpot(3));
      controller().clear();
      expect(state().slots, const LineupSlots(formationId: 'foot11_352'));
      expect(state().slots.isEmpty, isTrue);
    });
  });
}
