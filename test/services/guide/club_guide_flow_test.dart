import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/models/club_guide_progress.dart';
import 'package:viro_team_v2/services/guide/club_guide_flow.dart';

void main() {
  group('clubGuideSteps', () {
    test('sport sans fédération : pas d\'étape fédé', () {
      expect(clubGuideSteps(federationAvailable: false), [
        ClubGuideStep.home,
        ClubGuideStep.team,
        ClubGuideStep.teamCode,
        ClubGuideStep.event,
        ClubGuideStep.cancelEvent,
        ClubGuideStep.deleteEvent,
        ClubGuideStep.done,
      ]);
    });

    test('sport avec fédération : fédé juste après le code (même page)', () {
      final steps = clubGuideSteps(federationAvailable: true);
      expect(
        steps.indexOf(ClubGuideStep.federation),
        steps.indexOf(ClubGuideStep.teamCode) + 1,
      );
      expect(steps.last, ClubGuideStep.done);
    });

    test('nextClubGuideStep après le code et la suppression', () {
      expect(
        nextClubGuideStep(
          ClubGuideStep.teamCode,
          clubGuideSteps(federationAvailable: true),
        ),
        ClubGuideStep.federation,
      );
      expect(
        nextClubGuideStep(
          ClubGuideStep.deleteEvent,
          clubGuideSteps(federationAvailable: true),
        ),
        ClubGuideStep.done,
      );
      expect(
        nextClubGuideStep(
          ClubGuideStep.deleteEvent,
          clubGuideSteps(federationAvailable: false),
        ),
        ClubGuideStep.done,
      );
      expect(
        nextClubGuideStep(
          ClubGuideStep.done,
          clubGuideSteps(federationAvailable: false),
        ),
        isNull,
      );
    });

    test('étapes explicatives', () {
      expect(isFederationStepExplanatory(teamAlreadyLinked: true), isTrue);
      expect(isFederationStepExplanatory(teamAlreadyLinked: false), isFalse);
      expect(isTeamStepAChoice(existingTeamCount: 0), isFalse);
      expect(isTeamStepAChoice(existingTeamCount: 2), isTrue);
    });
  });

  group('pickClubGuideOffer', () {
    bool adminOf(String clubId) => clubId != 'notAdmin';

    test('club admin sans équipe ni état → proposé', () {
      expect(
        pickClubGuideOffer(
          clubIds: ['c1'],
          isAdmin: adminOf,
          teamCountByClub: {'c1': 0},
          guides: {},
        ),
        'c1',
      );
    });

    test('club avec équipe, non admin ou déjà répondu → rien', () {
      expect(
        pickClubGuideOffer(
          clubIds: ['c1'],
          isAdmin: adminOf,
          teamCountByClub: {'c1': 1},
          guides: {},
        ),
        isNull,
      );
      expect(
        pickClubGuideOffer(
          clubIds: ['notAdmin'],
          isAdmin: adminOf,
          teamCountByClub: {'notAdmin': 0},
          guides: {},
        ),
        isNull,
      );
      for (final status in ClubGuideStatus.values) {
        expect(
          pickClubGuideOffer(
            clubIds: ['c1'],
            isAdmin: adminOf,
            teamCountByClub: {'c1': 0},
            guides: {
              'c1': ClubGuideProgress(status: status, step: ClubGuideStep.home),
            },
          ),
          isNull,
        );
      }
    });

    test('équipes inconnues (chargement) → rien', () {
      expect(
        pickClubGuideOffer(
          clubIds: ['c1'],
          isAdmin: adminOf,
          teamCountByClub: {},
          guides: {},
        ),
        isNull,
      );
    });

    test('deux clubs éligibles → le premier de la liste', () {
      expect(
        pickClubGuideOffer(
          clubIds: ['c2', 'c1'],
          isAdmin: adminOf,
          teamCountByClub: {'c1': 0, 'c2': 0},
          guides: {},
        ),
        'c2',
      );
    });
  });

  group('pickClubGuideReminder', () {
    bool adminOf(String clubId) => clubId != 'notAdmin';
    ClubGuideProgress progress(ClubGuideStatus status) =>
        ClubGuideProgress(status: status, step: ClubGuideStep.team);

    test('remis à plus tard ou en cours → rappel', () {
      expect(
        pickClubGuideReminder(
          clubIds: ['c1'],
          isAdmin: adminOf,
          guides: {'c1': progress(ClubGuideStatus.skipped)},
        ),
        'c1',
      );
      expect(
        pickClubGuideReminder(
          clubIds: ['c1'],
          isAdmin: adminOf,
          guides: {'c1': progress(ClubGuideStatus.inProgress)},
        ),
        'c1',
      );
    });

    test('terminé, fermé ou non admin → pas de rappel', () {
      for (final status in [
        ClubGuideStatus.completed,
        ClubGuideStatus.dismissed,
      ]) {
        expect(
          pickClubGuideReminder(
            clubIds: ['c1'],
            isAdmin: adminOf,
            guides: {'c1': progress(status)},
          ),
          isNull,
        );
      }
      expect(
        pickClubGuideReminder(
          clubIds: ['notAdmin'],
          isAdmin: adminOf,
          guides: {'notAdmin': progress(ClubGuideStatus.skipped)},
        ),
        isNull,
      );
    });
  });
}
