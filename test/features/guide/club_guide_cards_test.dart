import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/providers/club_access_providers.dart';
import 'package:viro_team_v2/features/guide/providers/club_guide_controller.dart';
import 'package:viro_team_v2/features/guide/providers/club_guide_providers.dart';
import 'package:viro_team_v2/features/guide/widgets/club_guide_home_card.dart';
import 'package:viro_team_v2/features/guide/widgets/club_guide_replay_tile.dart';
import 'package:viro_team_v2/models/club_access.dart';
import 'package:viro_team_v2/models/club_permission.dart';

/// Contrôleur qui enregistre les appels de la carte et de la ligne.
class _RecordingController extends ClubGuideController {
  final calls = <String>[];

  @override
  ClubGuideSession? build() => null;

  @override
  Future<void> start({required String clubId, required bool replay}) async {
    calls.add('start:$clubId:$replay');
  }

  @override
  Future<void> later(String clubId) async => calls.add('later:$clubId');

  @override
  Future<void> dismiss(String clubId) async => calls.add('dismiss:$clubId');
}

Future<_RecordingController> _pump(
  WidgetTester tester, {
  required Widget child,
  ClubGuideHomeTarget? target,
  bool admin = true,
}) async {
  final controller = _RecordingController();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        clubGuideControllerProvider.overrideWith(() => controller),
        clubGuideHomeTargetProvider.overrideWithValue(target),
        clubAccessProvider.overrideWith(
          (ref, clubId) => ClubAccess(
            permissions: admin ? {ClubPermission.admin} : const {},
            coachTeamIds: const [],
            teamIds: const [],
          ),
        ),
      ],
      child: MaterialApp(
        theme: ViroTheme.light,
        home: Scaffold(body: ListView(children: [child])),
      ),
    ),
  );
  return controller;
}

void main() {
  testWidgets('proposition : C\'est parti lance le guide', (tester) async {
    final controller = await _pump(
      tester,
      child: const ClubGuideHomeCard(),
      target: (clubId: 'c1', isOffer: true),
    );
    expect(find.text(AppCopy.guide.offerTitle), findsOneWidget);
    await tester.tap(find.text(AppCopy.guide.offerStart));
    await tester.pump();
    expect(controller.calls, ['start:c1:false']);
  });

  testWidgets('proposition : Plus tard remet à plus tard', (tester) async {
    final controller = await _pump(
      tester,
      child: const ClubGuideHomeCard(),
      target: (clubId: 'c1', isOffer: true),
    );
    await tester.tap(find.text(AppCopy.guide.offerLater));
    await tester.pump();
    expect(controller.calls, ['later:c1']);
  });

  testWidgets('rappel : Reprendre et Ne plus afficher', (tester) async {
    final controller = await _pump(
      tester,
      child: const ClubGuideHomeCard(),
      target: (clubId: 'c1', isOffer: false),
    );
    expect(find.text(AppCopy.guide.reminderTitle), findsOneWidget);
    await tester.tap(find.text(AppCopy.guide.reminderResume));
    await tester.tap(find.text(AppCopy.guide.reminderDismiss));
    await tester.pump();
    expect(controller.calls, ['start:c1:false', 'dismiss:c1']);
  });

  testWidgets('rappel compact : boutons sur une ligne, cibles de 44', (
    tester,
  ) async {
    // Vraie police : celle des tests, bien plus large, fausse les retours.
    await (FontLoader(
      'Inter',
    )..addFont(rootBundle.load('assets/fonts/Inter-Variable.ttf'))).load();
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pump(
      tester,
      child: const ClubGuideHomeCard(),
      target: (clubId: 'c1', isOffer: false),
    );
    final dismiss = find.widgetWithText(
      TextButton,
      AppCopy.guide.reminderDismiss,
    );
    final resume = find.widgetWithText(
      ElevatedButton,
      AppCopy.guide.reminderResume,
    );
    expect(tester.getCenter(dismiss).dy, tester.getCenter(resume).dy);
    for (final button in [dismiss, resume]) {
      expect(tester.getSize(button).height, greaterThanOrEqualTo(44));
    }
  });

  testWidgets('sans cible : rien n\'est affiché', (tester) async {
    await _pump(tester, child: const ClubGuideHomeCard());
    expect(find.text(AppCopy.guide.offerTitle), findsNothing);
    expect(find.text(AppCopy.guide.reminderTitle), findsNothing);
  });

  testWidgets('Rejouer le guide : un admin lance un rejeu', (tester) async {
    final controller = await _pump(
      tester,
      child: const ClubGuideReplayTile(clubId: 'c1'),
    );
    await tester.tap(find.text(AppCopy.guide.replayGuide));
    await tester.pump();
    expect(controller.calls, ['start:c1:true']);
  });

  testWidgets('Rejouer le guide : absent pour un non-admin', (tester) async {
    await _pump(
      tester,
      child: const ClubGuideReplayTile(clubId: 'c1'),
      admin: false,
    );
    expect(find.text(AppCopy.guide.replayGuide), findsNothing);
  });
}
