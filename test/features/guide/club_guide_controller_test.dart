import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_detail_providers.dart';
import 'package:viro_team_v2/features/guide/providers/club_guide_controller.dart';
import 'package:viro_team_v2/features/guide/providers/club_launch_guides_provider.dart';
import 'package:viro_team_v2/features/teams/providers/team_providers.dart';
import 'package:viro_team_v2/models/club.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/club_guide_progress.dart';
import 'package:viro_team_v2/models/club_team.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/services/analytics_service.dart';
import 'package:viro_team_v2/services/event_service.dart';
import 'package:viro_team_v2/services/guide/club_guide_service.dart';

import '../../helpers/recording_analytics_client.dart';

class _FakeGuideService implements ClubGuideService {
  final saves = <({String clubId, ClubGuideProgress progress})>[];

  ClubGuideProgress get last => saves.last.progress;

  @override
  Future<void> saveProgress({
    required String uid,
    required String clubId,
    required ClubGuideProgress progress,
  }) async {
    saves.add((clubId: clubId, progress: progress));
  }
}

class _FakeEventService implements EventService {
  String? exampleId;
  final deleted = <String>[];
  int getEventCalls = 0;

  ClubEvent _example({bool canceled = false}) => ClubEvent(
    id: exampleId!,
    clubId: 'c1',
    type: EventTypes.training,
    title: 'Entraînement d’exemple',
    date: DateTime(2026, 12, 22),
    creatorId: 'u1',
    isGuideExample: true,
    canceled: canceled,
  );

  @override
  Future<String?> findGuideExampleEventId({
    required String clubId,
    required String creatorId,
  }) async => exampleId;

  @override
  Future<ClubEvent?> getEvent({
    required String clubId,
    required String eventId,
  }) async {
    getEventCalls++;
    return exampleId == null ? null : _example();
  }

  @override
  Future<void> deleteEvent({
    required String clubId,
    required String eventId,
    String? title,
    bool guideExample = false,
  }) async {
    if (guideExample) deleted.add(eventId);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Uid de test modifiable (simule une déconnexion).
class _Uid extends Notifier<String?> {
  @override
  String? build() => 'u1';

  void signOut() => state = null;
}

final _uidProvider = NotifierProvider<_Uid, String?>(_Uid.new);

const _team = ClubTeam(id: 't1', clubId: 'c1', name: 'Seniors');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeGuideService guides;
  late _FakeEventService events;
  late RecordingAnalyticsClient analyticsClient;

  ProviderContainer container({
    String sport = 'volley',
    List<ClubTeam> teams = const [],
    Map<String, ClubGuideProgress> progress = const {},
  }) {
    final c = ProviderContainer(
      overrides: [
        authUidProvider.overrideWith((ref) => ref.watch(_uidProvider)),
        viroUserProvider.overrideWith((ref) => Stream.value(null)),
        clubLaunchGuidesProvider.overrideWith((ref) => Stream.value(progress)),
        clubProvider.overrideWith(
          (ref, id) =>
              Stream.value(Club(id: id, name: 'AS Viro', sport: sport)),
        ),
        clubTeamsProvider.overrideWith((ref, id) => Stream.value(teams)),
        clubGuideServiceProvider.overrideWithValue(guides),
        eventServiceProvider.overrideWithValue(events),
        analyticsServiceProvider.overrideWithValue(
          AnalyticsService(client: analyticsClient),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  setUp(() {
    guides = _FakeGuideService();
    events = _FakeEventService();
    analyticsClient = RecordingAnalyticsClient();
  });

  Future<void> flush() => Future<void>.delayed(Duration.zero);
  List<String> captured() => [
    for (final c in analyticsClient.captures) c.eventName,
  ];

  ClubGuideController controllerOf(ProviderContainer c) =>
      c.read(clubGuideControllerProvider.notifier);

  test('start : étape accueil, état en cours sauvegardé, analytics', () async {
    final c = container();
    await controllerOf(c).start(clubId: 'c1', replay: false);
    await flush();
    final session = c.read(clubGuideControllerProvider)!;
    expect(session.step, ClubGuideStep.home);
    expect(session.steps, contains(ClubGuideStep.federation));
    expect(guides.last.status, ClubGuideStatus.inProgress);
    expect(captured(), contains('club_guide_started'));
  });

  test('sport sans fédé : pas d\'étape fédération', () async {
    final c = container(sport: 'tennis', teams: const [_team]);
    await controllerOf(c).start(clubId: 'c1', replay: false);
    expect(
      c.read(clubGuideControllerProvider)!.steps,
      isNot(contains(ClubGuideStep.federation)),
    );
  });

  test('start : la session porte le nom du club du guide', () async {
    final c = container();
    await controllerOf(c).start(clubId: 'c1', replay: false);
    expect(c.read(clubGuideControllerProvider)!.clubName, 'AS Viro');
  });

  test('accueil : une seule bulle, Suivant passe à l\'équipe', () async {
    final c = container();
    final controller = controllerOf(c);
    await controller.start(clubId: 'c1', replay: false);
    await controller.next();
    expect(c.read(clubGuideControllerProvider)!.step, ClubGuideStep.team);
  });

  test(
    'teamCreated à l\'étape équipe → code, teamId retenu ; hors étape ignoré',
    () async {
      final c = container();
      final controller = controllerOf(c);
      await controller.start(clubId: 'c1', replay: false);
      await controller.reportAction(ClubGuideAction.teamCreated, teamId: 't1');
      expect(c.read(clubGuideControllerProvider)!.step, ClubGuideStep.home);

      await controller.skipStep();
      await controller.reportAction(ClubGuideAction.teamCreated, teamId: 't1');
      final session = c.read(clubGuideControllerProvider)!;
      expect(session.step, ClubGuideStep.teamCode);
      expect(session.teamId, 't1');
      expect(guides.last.teamId, 't1');
    },
  );

  test(
    'code généré : l\'étape montre le code puis Suivant passe à la fédé',
    () async {
      final c = container();
      final controller = controllerOf(c);
      await controller.start(clubId: 'c1', replay: false);
      await controller.skipStep();
      await controller.reportAction(ClubGuideAction.teamCreated, teamId: 't1');
      await controller.reportAction(ClubGuideAction.teamCodeGenerated);
      expect(c.read(clubGuideControllerProvider)!.actionDone, isTrue);
      expect(c.read(clubGuideControllerProvider)!.step, ClubGuideStep.teamCode);
      await controller.next();
      expect(
        c.read(clubGuideControllerProvider)!.step,
        ClubGuideStep.federation,
      );
      // Lien de poule pas sous la main : Suivant passe à l'événement.
      await controller.next();
      expect(c.read(clubGuideControllerProvider)!.step, ClubGuideStep.event);
    },
  );

  test('exemple créé puis annulé : relu par id, étape suppression', () async {
    final c = container(sport: 'tennis', teams: const [_team]);
    final controller = controllerOf(c);
    await controller.start(clubId: 'c1', replay: false);
    await controller.skipStep(); // accueil
    await controller.skipStep(); // équipe
    await controller.skipStep(); // code
    events.exampleId = 'ex1';
    await controller.reportAction(ClubGuideAction.exampleEventCreated);
    var session = c.read(clubGuideControllerProvider)!;
    expect(session.step, ClubGuideStep.cancelEvent);
    expect(session.exampleEvent?.id, 'ex1');

    final callsBefore = events.getEventCalls;
    await controller.reportAction(ClubGuideAction.exampleEventCanceled);
    session = c.read(clubGuideControllerProvider)!;
    expect(session.step, ClubGuideStep.deleteEvent);
    expect(events.getEventCalls, greaterThan(callsBefore));
  });

  test(
    'événement passé : annuler / supprimer sautés (non applicables)',
    () async {
      final c = container(sport: 'tennis', teams: const [_team]);
      final controller = controllerOf(c);
      await controller.start(clubId: 'c1', replay: false);
      for (var i = 0; i < 4; i++) {
        await controller.skipStep();
      }
      expect(c.read(clubGuideControllerProvider)!.step, ClubGuideStep.done);
    },
  );

  test('quitter avec un exemple en base : supprimé, sortie tracée', () async {
    final c = container();
    final controller = controllerOf(c);
    await controller.start(clubId: 'c1', replay: false);
    events.exampleId = 'ex1';
    await controller.exit();
    await flush();
    expect(events.deleted, ['ex1']);
    expect(c.read(clubGuideControllerProvider), isNull);
    expect(guides.last.status, ClubGuideStatus.inProgress);
    expect(captured(), contains('club_guide_exited'));
  });

  test('dernière étape : terminé sauvegardé et tracé', () async {
    final c = container(sport: 'tennis', teams: const [_team]);
    final controller = controllerOf(c);
    await controller.start(clubId: 'c1', replay: false);
    for (var i = 0; i < 4; i++) {
      await controller.skipStep();
    }
    await controller.next();
    await flush();
    expect(c.read(clubGuideControllerProvider), isNull);
    expect(guides.last.status, ClubGuideStatus.completed);
    expect(captured(), contains('club_guide_completed'));
  });

  test(
    'terminé après avoir passé annuler/supprimer : exemple supprimé',
    () async {
      final c = container(sport: 'tennis', teams: const [_team]);
      final controller = controllerOf(c);
      await controller.start(clubId: 'c1', replay: false);
      for (var i = 0; i < 4; i++) {
        await controller.skipStep();
      }
      events.exampleId = 'ex1';
      await controller.next();
      await flush();
      expect(events.deleted, ['ex1']);
    },
  );

  test('déconnexion : la session du guide est fermée', () async {
    final c = container();
    final controller = controllerOf(c);
    await controller.start(clubId: 'c1', replay: false);
    expect(c.read(clubGuideControllerProvider), isNotNull);
    c.read(_uidProvider.notifier).signOut();
    await flush();
    expect(c.read(clubGuideControllerProvider), isNull);
  });

  test('plus tard et ne plus afficher', () async {
    final c = container();
    await controllerOf(c).later('c1');
    expect(guides.last.status, ClubGuideStatus.skipped);
    await controllerOf(c).dismiss('c1');
    expect(guides.last.status, ClubGuideStatus.dismissed);
  });

  test(
    'rejeu avec équipes : étape explicative, équipe en tête de la liste Gérer',
    () async {
      final c = container(
        teams: const [
          ClubTeam(id: 't9', clubId: 'c1', name: 'Zèbres'),
          ClubTeam(id: 't8', clubId: 'c1', name: 'Abeilles'),
        ],
      );
      await controllerOf(c).start(clubId: 'c1', replay: true);
      final session = c.read(clubGuideControllerProvider)!;
      // Pas la première en base : la première affichée (tri par nom).
      expect(session.teamId, 't8');
      expect(session.teamExplanatory, isTrue);
      expect(captured(), contains('club_guide_replayed'));
    },
  );

  test(
    'reprise à « annuler » sans exemple (supprimé à la sortie) : étape événement',
    () async {
      final c = container(
        sport: 'tennis',
        teams: const [_team],
        progress: const {
          'c1': ClubGuideProgress(
            status: ClubGuideStatus.inProgress,
            step: ClubGuideStep.cancelEvent,
          ),
        },
      );
      await controllerOf(c).start(clubId: 'c1', replay: false);
      expect(c.read(clubGuideControllerProvider)!.step, ClubGuideStep.event);
    },
  );

  test('équipe passée sans équipe : tout le reste saute, fin', () async {
    final c = container();
    final controller = controllerOf(c);
    await controller.start(clubId: 'c1', replay: false);
    await controller.skipStep(); // accueil
    await controller.skipStep(); // équipe
    expect(c.read(clubGuideControllerProvider)!.step, ClubGuideStep.done);
  });

  Future<ClubGuideController> atCancelStep(ProviderContainer c) async {
    final controller = controllerOf(c);
    await controller.start(clubId: 'c1', replay: false);
    await controller.skipStep(); // accueil
    await controller.skipStep(); // équipe
    await controller.skipStep(); // code
    events.exampleId = 'ex1';
    await controller.reportAction(ClubGuideAction.exampleEventCreated);
    return controller;
  }

  test('annuler : la fiche est présentée avant le bouton', () async {
    final c = container(sport: 'tennis', teams: const [_team]);
    final controller = await atCancelStep(c);
    var session = c.read(clubGuideControllerProvider)!;
    expect(session.isReadOnly, isTrue);
    expect(session.isExplanatory, isTrue);

    await controller.next();
    session = c.read(clubGuideControllerProvider)!;
    expect(session.step, ClubGuideStep.cancelEvent);
    expect(session.detailSeen, isTrue);
    expect(session.isExplanatory, isFalse);
  });

  test('exemple supprimé sans être annulé : fin du guide', () async {
    final c = container(sport: 'tennis', teams: const [_team]);
    final controller = await atCancelStep(c);
    await controller.reportAction(ClubGuideAction.exampleEventDeleted);
    expect(c.read(clubGuideControllerProvider)!.step, ClubGuideStep.done);
  });

  test('reprise : équipe du guide supprimée depuis', () async {
    const progress = {
      'c1': ClubGuideProgress(
        status: ClubGuideStatus.inProgress,
        step: ClubGuideStep.teamCode,
        teamId: 'disparue',
      ),
    };
    final withTeam = container(teams: const [_team], progress: progress);
    await controllerOf(withTeam).start(clubId: 'c1', replay: false);
    expect(withTeam.read(clubGuideControllerProvider)!.teamId, 't1');

    final without = container(progress: progress);
    await controllerOf(without).start(clubId: 'c1', replay: false);
    expect(without.read(clubGuideControllerProvider)!.step, ClubGuideStep.team);
  });
}
