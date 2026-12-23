import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/guide/providers/club_guide_controller.dart';
import 'package:viro_team_v2/features/guide/providers/club_guide_providers.dart';
import 'package:viro_team_v2/features/guide/widgets/club_guide_help_button.dart';
import 'package:viro_team_v2/features/manual/providers/manual_providers.dart';
import 'package:viro_team_v2/providers/app_releases_provider.dart';
import 'package:viro_team_v2/widgets/common/viro_new_dot.dart';

class _RecordingController extends ClubGuideController {
  final calls = <String>[];

  @override
  ClubGuideSession? build() => null;

  @override
  Future<void> start({required String clubId, required bool replay}) async {
    calls.add('start:$clubId:$replay');
  }
}

Future<_RecordingController> _pump(
  WidgetTester tester, {
  required String? guideClubId,
  bool canOpenManual = true,
  bool unseenRelease = false,
}) async {
  final controller = _RecordingController();
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) =>
            Scaffold(appBar: AppBar(actions: const [ClubGuideHelpButton()])),
      ),
    ],
    errorBuilder: (_, state) => Scaffold(body: Text('route:${state.uri}')),
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        clubGuideControllerProvider.overrideWith(() => controller),
        clubGuideHelpClubIdProvider.overrideWithValue(guideClubId),
        canOpenManualProvider.overrideWithValue(canOpenManual),
        hasUnseenReleaseProvider.overrideWithValue(unseenRelease),
      ],
      child: MaterialApp.router(theme: ViroTheme.light, routerConfig: router),
    ),
  );
  return controller;
}

Future<void> _openHelp(WidgetTester tester) async {
  await tester.tap(find.byTooltip(AppCopy.guide.helpTooltip));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('admin : mode d\'emploi et guide à rejouer', (tester) async {
    final controller = await _pump(tester, guideClubId: 'c1');
    await _openHelp(tester);
    expect(find.text(AppCopy.guide.helpTitle), findsOneWidget);
    expect(find.text(AppCopy.manual.title), findsOneWidget);
    await tester.tap(find.text(AppCopy.guide.replayGuide));
    await tester.pumpAndSettle();
    expect(controller.calls, ['start:c1:true']);
    expect(find.text(AppCopy.guide.helpTitle), findsNothing);
  });

  testWidgets('coach : mode d\'emploi seul, qui ferme la feuille', (
    tester,
  ) async {
    await _pump(tester, guideClubId: null);
    await _openHelp(tester);
    expect(find.text(AppCopy.guide.replayGuide), findsNothing);
    await tester.tap(find.text(AppCopy.manual.title));
    await tester.pumpAndSettle();
    expect(find.text('route:/manual'), findsOneWidget);
    expect(find.text(AppCopy.guide.helpTitle), findsNothing);
  });

  testWidgets('petit écran, grands caractères : la feuille défile', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 400);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await _pump(tester, guideClubId: 'c1');
    await _openHelp(tester);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text(AppCopy.guide.replayGuide));
    await tester.pumpAndSettle();
    expect(find.text(AppCopy.guide.replayGuide).hitTestable(), findsOneWidget);
  });

  testWidgets('nouveautés à voir : pastille sur le « ? » et la carte', (
    tester,
  ) async {
    final dot = find.bySemanticsLabel(RegExp(AppCopy.common.newContent));
    await _pump(tester, guideClubId: 'c1', unseenRelease: true);
    expect(dot, findsOneWidget);
    await _openHelp(tester);
    // La feuille masque la barre aux lecteurs d'écran : reste la carte.
    expect(dot, findsWidgets);
    expect(
      find.ancestor(
        of: find.text(AppCopy.manual.title),
        matching: find.byWidgetPredicate((w) => w is ViroNewDot && w.visible),
      ),
      findsOneWidget,
    );
  });

  testWidgets('nouveautés vues : aucune pastille', (tester) async {
    await _pump(tester, guideClubId: 'c1');
    await _openHelp(tester);
    expect(
      find.bySemanticsLabel(RegExp(AppCopy.common.newContent)),
      findsNothing,
    );
  });

  testWidgets('ni admin ni coach : pas de bouton d\'aide', (tester) async {
    await _pump(tester, guideClubId: null, canOpenManual: false);
    expect(find.byTooltip(AppCopy.guide.helpTooltip), findsNothing);
  });
}
