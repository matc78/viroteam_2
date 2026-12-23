import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/features/guide/providers/club_guide_controller.dart';
import 'package:viro_team_v2/features/guide/providers/club_guide_team_focus.dart';
import 'package:viro_team_v2/features/planning/utils/add_event_form_controller.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/models/club.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/club_team.dart';
import 'package:viro_team_v2/services/event_service.dart';
import 'package:viro_team_v2/features/guide/utils/club_guide_step_text.dart';

class _FixedController extends ClubGuideController {
  _FixedController(this.session);

  final ClubGuideSession? session;

  @override
  ClubGuideSession? build() => session;
}

ClubGuideSession _session(ClubGuideStep step) => ClubGuideSession(
  clubId: 'c1',
  steps: clubGuideSteps(federationAvailable: true),
  step: step,
  startedAt: DateTime(2026, 12, 21),
  teamId: 't1',
);

/// Enregistre les arguments nommés de `createEvents`.
class _RecordingEventService implements EventService {
  Map<Symbol, dynamic>? created;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #createEvents) {
      created = invocation.namedArguments;
      return Future<int>.value(1);
    }
    return super.noSuchMethod(invocation);
  }
}

void main() {
  test(
    'mode exemple : entraînement de demain, équipe du guide, sans série',
    () {
      final form = AddEventFormController();
      addTearDown(form.dispose);
      form.isRecurring = true;
      form.prefillGuideExample(teamId: 't1');
      final now = DateTime.now();
      expect(form.guideExample, isTrue);
      expect(form.type, EventTypes.training);
      expect(form.teamId, 't1');
      expect(form.isRecurring, isFalse);
      expect(form.recurrenceEndDate, isNull);
      expect(form.date, DateTime(now.year, now.month, now.day + 1));
    },
  );

  test(
    'exemple enregistré : titre d\'exemple et drapeau guideExample',
    () async {
      final form = AddEventFormController();
      addTearDown(form.dispose);
      form.prefillGuideExample(teamId: 't1');
      form.locationController.text = 'Gymnase';
      final events = _RecordingEventService();
      final count = await form.save(
        clubId: 'c1',
        creatorId: 'u1',
        club: const Club(id: 'c1', name: 'AS Viro', sport: 'volley'),
        teams: const [ClubTeam(id: 't1', clubId: 'c1', name: 'Seniors')],
        members: const [],
        eventService: events,
      );
      expect(count, 1);
      expect(events.created?[#title], AppCopy.guide.exampleEventTitle);
      expect(events.created?[#guideExample], isTrue);
    },
  );

  test('passages : du plus profond (même page) au plus haut (accueil)', () {
    expect(ClubGuideAnchors.waypointsFor(ClubGuideStep.team), [
      ClubGuideAnchors.teamsManageTab,
      ClubGuideAnchors.clubMenuTeams,
      ClubGuideAnchors.clubMenuButton,
      ClubGuideAnchors.homeClub,
    ]);
    // Planning d'un autre jour : pas de détour par le menu (boucle), le
    // repli ouvre le planning sur le jour de l'exemple.
    expect(ClubGuideAnchors.waypointsFor(ClubGuideStep.cancelEvent), [
      ClubGuideAnchors.planningExampleEvent,
    ]);
    expect(ClubGuideAnchors.waypointsFor(ClubGuideStep.home), isEmpty);
  });

  test('annuler : la fiche de l\'exemple, puis le bouton', () {
    expect(ClubGuideAnchors.forStep(ClubGuideStep.cancelEvent), [
      ClubGuideAnchors.eventInfo,
    ]);
    expect(
      ClubGuideAnchors.forStep(ClubGuideStep.cancelEvent, detailSeen: true),
      [ClubGuideAnchors.eventCancel],
    );
  });

  test('exemple dans un club sans lieu : rien ne bloque « Créer »', () {
    const club = Club(id: 'c1', name: 'AS Viro', sport: 'volley');
    final form = AddEventFormController();
    addTearDown(form.dispose);
    form.teamId = 't1';
    expect(form.canCreate(club), isFalse);
    form.prefillGuideExample(teamId: 't1');
    expect(form.canCreate(club), isTrue);
    expect(form.validationMessage(club), isNull);
  });

  test('la carte de l\'équipe du guide est visée aux étapes code et fédé', () {
    for (final (step, expected) in [
      (ClubGuideStep.teamCode, true),
      (ClubGuideStep.federation, true),
      (ClubGuideStep.event, false),
    ]) {
      final container = ProviderContainer(
        overrides: [
          clubGuideControllerProvider.overrideWith(
            () => _FixedController(_session(step)),
          ),
        ],
      );
      addTearDown(container.dispose);
      expect(
        container.read(
          clubGuideTeamFocusProvider((clubId: 'c1', teamId: 't1')),
        ),
        expected,
      );
      expect(
        container.read(
          clubGuideTeamFocusProvider((clubId: 'c1', teamId: 't2')),
        ),
        isFalse,
      );
    }
  });

  test('fédé : feuille du lien libre ; exemple annulé repris au planning', () {
    expect(ClubGuideAnchors.forStep(ClubGuideStep.federation), [
      ClubGuideAnchors.federationLink,
    ]);
    expect(ClubGuideAnchors.waypointsFor(ClubGuideStep.deleteEvent), [
      ClubGuideAnchors.planningExampleEvent,
    ]);
    final session = ClubGuideSession(
      clubId: 'c1',
      steps: clubGuideSteps(federationAvailable: true),
      step: ClubGuideStep.federation,
      startedAt: DateTime(2026, 12, 22),
    );
    expect(session.isExplanatory, isTrue);
    expect(
      clubGuideWaypointText(
        ClubGuideAnchors.planningExampleEvent,
        step: ClubGuideStep.deleteEvent,
      ).title,
      AppCopy.guide.waypointCanceledTitle,
    );
  });
}
