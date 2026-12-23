import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:viro_team_v2/config/viro_guide.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/providers/club_access_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_detail_providers.dart';
import 'package:viro_team_v2/models/club.dart';
import 'package:viro_team_v2/features/club/providers/club_audience_providers.dart';
import 'package:viro_team_v2/features/guide/providers/club_guide_controller.dart';
import 'package:viro_team_v2/features/guide/widgets/club_guide_host.dart';
import 'package:viro_team_v2/features/members/providers/member_providers.dart';
import 'package:viro_team_v2/features/planning/widgets/planning_event_detail_sheet.dart';
import 'package:viro_team_v2/features/teams/providers/team_providers.dart';
import 'package:viro_team_v2/models/club_access.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/club_member.dart';
import 'package:viro_team_v2/models/club_permission.dart';
import 'package:viro_team_v2/models/club_team.dart';
import 'package:viro_team_v2/widgets/guide/viro_guide_target.dart';

/// Contrôleur figé à une étape (aucun accès Firestore).
class _FixedController extends ClubGuideController {
  @override
  Future<void> next() async => state = state!.copyWith(detailSeen: true);

  _FixedController(this.step);

  final ClubGuideStep step;

  @override
  ClubGuideSession? build() => ClubGuideSession(
    clubId: 'c1',
    steps: clubGuideSteps(federationAvailable: false),
    step: step,
    startedAt: DateTime(2026, 12, 23),
    teamId: 't1',
  );
}

final _playerIds = [for (var i = 0; i < 25; i++) 'p$i'];

/// Planning réduit à la tuile de l'exemple, qui ouvre la vraie fiche.
Future<void> _pump(
  WidgetTester tester, {
  required ClubGuideStep step,
  required bool canceled,
}) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final event = ClubEvent(
    id: 'ex1',
    clubId: 'c1',
    type: EventTypes.training,
    title: AppCopy.guide.exampleEventTitle,
    date: DateTime(2026, 12, 24),
    creatorId: 'u1',
    teamMemberIds: _playerIds,
    teamIds: const ['t1'],
    isGuideExample: true,
    canceled: canceled,
  );
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(
          body: Builder(
            builder: (context) => ViroGuideTarget(
              anchorId: ClubGuideAnchors.planningExampleEvent,
              child: TextButton(
                onPressed: () => PlanningEventDetailSheet.show(
                  context: context,
                  clubId: 'c1',
                  event: event,
                  onCanceled: () {},
                  rsvpAudience: RsvpAudience.selectedAudience,
                ),
                child: const Text('tuile'),
              ),
            ),
          ),
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        clubGuideControllerProvider.overrideWith(() => _FixedController(step)),
        goRouterProvider.overrideWithValue(router),
        clubAccessProvider('c1').overrideWithValue(
          const ClubAccess(
            permissions: {ClubPermission.admin},
            coachTeamIds: [],
            teamIds: [],
          ),
        ),
        clubProvider('c1').overrideWith(
          (ref) => Stream.value(
            const Club(id: 'c1', name: 'AS Viro', sport: 'volley'),
          ),
        ),
        rsvpTargetProvider('c1').overrideWith((ref) async => null),
        clubTeamsProvider('c1').overrideWith(
          (ref) => Stream.value([
            ClubTeam(
              id: 't1',
              clubId: 'c1',
              name: 'Seniors',
              playerIds: _playerIds,
            ),
          ]),
        ),
        clubMembersProvider('c1').overrideWith(
          (ref) => Stream.value([
            for (final id in _playerIds)
              ClubMember(memberId: id, status: 'active', displayName: id),
          ]),
        ),
      ],
      child: MaterialApp.router(
        theme: ViroTheme.light,
        routerConfig: router,
        builder: (context, child) => ClubGuideHost(child: child!),
      ),
    ),
  );
  await _elapse(tester, const Duration(seconds: 3));
  await tester.tap(find.text('tuile'));
  await tester.pump();
}

/// Laisse passer [duration] au rythme du sondage du guide.
Future<void> _elapse(WidgetTester tester, Duration duration) async {
  final ticks =
      duration.inMilliseconds ~/ ClubGuideTiming.targetPoll.inMilliseconds;
  for (var i = 0; i < ticks; i++) {
    await tester.pump(ClubGuideTiming.targetPoll);
  }
}

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  testWidgets(
    'suppression, gros effectif : la fiche reste ouverte et montre Supprimer',
    (tester) async {
      await _pump(tester, step: ClubGuideStep.deleteEvent, canceled: true);
      await _elapse(tester, const Duration(seconds: 6));

      expect(find.byType(PlanningEventDetailSheet), findsOneWidget);
      expect(find.text(AppCopy.guide.deleteEventTitle), findsOneWidget);
      final delete = tester.getRect(
        find.text(AppCopy.planning.deleteEventAction),
      );
      expect(delete.bottom, lessThanOrEqualTo(800));
      // Déjà annulé : pas de second bouton « Annuler » sous la bulle.
      expect(find.text(AppCopy.planning.cancelEventAction), findsNothing);
    },
  );

  testWidgets('annulation : la fiche est montrée avant de défiler', (
    tester,
  ) async {
    await _pump(tester, step: ClubGuideStep.cancelEvent, canceled: false);
    await _elapse(tester, const Duration(seconds: 6));
    final sheet = find.byType(PlanningEventDetailSheet);
    final scrollable = tester.state<ScrollableState>(
      find.descendant(of: sheet, matching: find.byType(Scrollable)).first,
    );
    expect(find.text(AppCopy.guide.eventInfoTitle), findsOneWidget);
    expect(scrollable.position.pixels, 0);

    await tester.tap(find.text(AppCopy.guide.next));
    await _elapse(tester, const Duration(milliseconds: 500));
    // Défilement en cours : pas de bulle qui saute d'un endroit à l'autre.
    expect(scrollable.position.pixels, greaterThan(0));
    expect(find.text(AppCopy.guide.cancelEventTitle), findsNothing);

    await _elapse(tester, const Duration(seconds: 2));
    expect(find.text(AppCopy.guide.cancelEventTitle), findsOneWidget);
    expect(
      tester.getRect(find.text(AppCopy.planning.cancelEventAction)).bottom,
      lessThanOrEqualTo(800),
    );
  });
}
