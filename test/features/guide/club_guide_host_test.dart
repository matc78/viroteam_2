import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/config/viro_guide.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/guide/providers/club_guide_controller.dart';
import 'package:viro_team_v2/features/guide/services/club_guide_analytics.dart';
import 'package:viro_team_v2/features/guide/widgets/club_guide_host.dart';
import 'package:viro_team_v2/widgets/guide/viro_guide_overlay.dart';
import 'package:viro_team_v2/widgets/guide/viro_guide_target.dart';

/// Contrôleur figé sur une session, qui enregistre les étapes passées.
class _FakeController extends ClubGuideController {
  _FakeController(this.initial);

  final ClubGuideSession initial;
  final skipped = <ClubGuideSkipReason>[];

  /// Nouvelle instance de session, même étape (rafraîchit l'hôte).
  void poke() => state = state!.copyWith();

  /// Passe à [step] sans rien d'autre (comme `next` du vrai contrôleur).
  void goTo(ClubGuideStep step) => state = state!.copyWith(step: step);

  @override
  ClubGuideSession? build() => initial;

  @override
  Future<void> skipStep({
    ClubGuideSkipReason reason = ClubGuideSkipReason.user,
  }) async {
    skipped.add(reason);
  }
}

ClubGuideSession _session(ClubGuideStep step) => ClubGuideSession(
  clubId: 'c1',
  steps: clubGuideSteps(federationAvailable: false),
  step: step,
  startedAt: DateTime(2026, 12, 21),
);

Future<_FakeController> _pump(
  WidgetTester tester, {
  required ClubGuideStep step,
  required Widget home,
  bool actionDone = false,
  Widget? other,
}) async {
  final controller = _FakeController(
    _session(step).copyWith(actionDone: actionDone),
  );
  final router = GoRouter(
    initialLocation: '/home',
    routes: [
      GoRoute(path: '/home', builder: (_, _) => home),
      if (other != null) GoRoute(path: '/other', builder: (_, _) => other),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        clubGuideControllerProvider.overrideWith(() => controller),
        goRouterProvider.overrideWithValue(router),
      ],
      child: MaterialApp.router(
        theme: ViroTheme.light,
        routerConfig: router,
        builder: (context, child) => ClubGuideHost(child: child!),
      ),
    ),
  );
  await tester.pump();
  return controller;
}

void main() {
  testWidgets('cible présente : la bulle de l\'étape s\'affiche', (
    tester,
  ) async {
    await _pump(
      tester,
      step: ClubGuideStep.home,
      home: const Scaffold(
        body: Center(
          child: ViroGuideTarget(
            anchorId: ClubGuideAnchors.homeFeed,
            child: SizedBox(width: 100, height: 40),
          ),
        ),
      ),
    );
    await tester.pump(ClubGuideTiming.revealDelay);
    await tester.pump(ClubGuideTiming.targetPoll);
    expect(find.byType(ViroGuideOverlay), findsOneWidget);
  });

  testWidgets('nouvelle page : la bulle attend avant de s\'afficher', (
    tester,
  ) async {
    await _pump(
      tester,
      step: ClubGuideStep.home,
      home: const Scaffold(
        body: Center(
          child: ViroGuideTarget(
            anchorId: ClubGuideAnchors.homeFeed,
            child: SizedBox(width: 100, height: 40),
          ),
        ),
      ),
    );
    await tester.pump(ClubGuideTiming.targetPoll * 2);
    expect(find.byType(ViroGuideOverlay), findsNothing);
    await tester.pump(ClubGuideTiming.revealDelay);
    expect(find.byType(ViroGuideOverlay), findsOneWidget);
  });

  testWidgets(
    'cible sur une autre page : bulle de passage sur le club, pas de saut',
    (tester) async {
      final controller = await _pump(
        tester,
        step: ClubGuideStep.team,
        home: const Scaffold(
          body: Center(
            child: ViroGuideTarget(
              anchorId: ClubGuideAnchors.homeClub,
              child: SizedBox(width: 100, height: 40),
            ),
          ),
        ),
      );
      await tester.pump(ClubGuideTiming.revealDelay);
      await tester.pump(ClubGuideTiming.targetTimeout);
      expect(find.text(AppCopy.guide.waypointClubTitle), findsOneWidget);
      expect(controller.skipped, isEmpty);
    },
  );

  testWidgets(
    'cible introuvable au-delà du délai : étape passée target_missing',
    (tester) async {
      final controller = await _pump(
        tester,
        step: ClubGuideStep.home,
        home: const Scaffold(body: SizedBox()),
      );
      await tester.pump(ClubGuideTiming.fallbackDelay);
      await tester.pump(ClubGuideTiming.targetTimeout);
      await tester.pump(ClubGuideTiming.targetPoll);
      expect(controller.skipped, [ClubGuideSkipReason.targetMissing]);
      expect(find.byType(ViroGuideOverlay), findsNothing);
    },
  );

  testWidgets(
    'rafraîchissements sans que le temps passe : pas de saut prématuré',
    (tester) async {
      final controller = await _pump(
        tester,
        step: ClubGuideStep.home,
        home: const Scaffold(body: SizedBox()),
      );
      await tester.pump(ClubGuideTiming.targetPoll);
      for (var i = 0; i < 20; i++) {
        controller.poke();
        await tester.pump();
      }
      expect(controller.skipped, isEmpty);
    },
  );

  testWidgets(
    'changement d\'étape : l\'ancienne bulle ne reste pas sur l\'ancienne cible',
    (tester) async {
      final controller = await _pump(
        tester,
        step: ClubGuideStep.home,
        home: const Scaffold(
          body: Center(
            child: ViroGuideTarget(
              anchorId: ClubGuideAnchors.homeFeed,
              child: SizedBox(width: 100, height: 40),
            ),
          ),
        ),
      );
      await tester.pump(ClubGuideTiming.revealDelay);
      await tester.pump(ClubGuideTiming.targetPoll);
      expect(find.byType(ViroGuideOverlay), findsOneWidget);
      controller.goTo(ClubGuideStep.teamCode);
      await tester.pump();
      expect(find.byType(ViroGuideOverlay), findsNothing);
    },
  );

  testWidgets('étape suivante sous la feuille du guide : la feuille se ferme', (
    tester,
  ) async {
    final controller = await _pump(
      tester,
      step: ClubGuideStep.teamCode,
      actionDone: true,
      home: Scaffold(
        body: Column(
          children: [
            const ViroGuideTarget(
              anchorId: ClubGuideAnchors.federationLink,
              child: SizedBox(width: 100, height: 40),
            ),
            Builder(
              builder: (context) => TextButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  builder: (_) => const ViroGuideTarget(
                    anchorId: ClubGuideAnchors.teamCode,
                    child: SizedBox(
                      width: 100,
                      height: 40,
                      child: Text('code'),
                    ),
                  ),
                ),
                child: const Text('ouvrir'),
              ),
            ),
          ],
        ),
      ),
    );
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();
    await tester.pump(ClubGuideTiming.revealDelay);
    await tester.pump(ClubGuideTiming.targetPoll);
    expect(find.byType(ViroGuideOverlay), findsOneWidget);

    controller.goTo(ClubGuideStep.federation);
    await tester.pump(ClubGuideTiming.targetPoll);
    await tester.pumpAndSettle();
    expect(find.text('code'), findsNothing);
    await tester.pump(ClubGuideTiming.revealDelay);
    await tester.pump(ClubGuideTiming.targetPoll);
    expect(find.byType(ViroGuideOverlay), findsOneWidget);
    expect(controller.skipped, isEmpty);
  });

  testWidgets(
    'passage caché sous la page ouverte, cible absente : retour en arrière',
    (tester) async {
      await _pump(
        tester,
        step: ClubGuideStep.event,
        home: const Scaffold(
          body: Center(
            child: ViroGuideTarget(
              anchorId: ClubGuideAnchors.clubMenuButton,
              child: SizedBox(width: 60, height: 60),
            ),
          ),
        ),
        other: const Scaffold(body: Text('équipes')),
      );
      final context = tester.element(find.byType(ViroGuideTarget));
      unawaited(GoRouter.of(context).push('/other'));
      await tester.pumpAndSettle();
      expect(find.text('équipes'), findsOneWidget);

      await tester.pump(ClubGuideTiming.fallbackDelay);
      await tester.pump(ClubGuideTiming.targetPoll);
      await tester.pumpAndSettle();
      expect(find.text('équipes'), findsNothing);
      await tester.pump(ClubGuideTiming.revealDelay);
      await tester.pump(ClubGuideTiming.targetPoll);
      expect(find.text(AppCopy.guide.waypointMenuTitle), findsOneWidget);
    },
  );

  testWidgets(
    'page ouverte par-dessus le passage montré : la bulle disparaît aussitôt',
    (tester) async {
      await _pump(
        tester,
        step: ClubGuideStep.event,
        home: const Scaffold(
          body: Center(
            child: ViroGuideTarget(
              anchorId: ClubGuideAnchors.clubMenuButton,
              child: SizedBox(width: 60, height: 60),
            ),
          ),
        ),
        other: const Scaffold(body: Text('équipes')),
      );
      await tester.pump(ClubGuideTiming.revealDelay);
      await tester.pump(ClubGuideTiming.targetPoll);
      expect(find.byType(ViroGuideOverlay), findsOneWidget);
      final context = tester.element(find.byType(ViroGuideTarget));
      unawaited(GoRouter.of(context).push('/other'));
      await tester.pumpAndSettle();
      await tester.pump(ClubGuideTiming.targetPoll);
      expect(find.byType(ViroGuideOverlay), findsNothing);
    },
  );

  testWidgets('étape finale : bulle centrée sans cible', (tester) async {
    await _pump(
      tester,
      step: ClubGuideStep.done,
      home: const Scaffold(body: SizedBox()),
    );
    expect(find.byType(ViroGuideOverlay), findsOneWidget);
  });
}
