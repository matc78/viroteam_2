import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/guide/providers/club_guide_controller.dart';
import 'package:viro_team_v2/features/guide/providers/club_guide_providers.dart';
import 'package:viro_team_v2/features/guide/widgets/club_guide_help_button.dart';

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
  required String? helpClubId,
}) async {
  final controller = _RecordingController();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        clubGuideControllerProvider.overrideWith(() => controller),
        clubGuideHelpClubIdProvider.overrideWithValue(helpClubId),
      ],
      child: MaterialApp(
        theme: ViroTheme.light,
        home: Scaffold(appBar: AppBar(actions: const [ClubGuideHelpButton()])),
      ),
    ),
  );
  return controller;
}

void main() {
  testWidgets('admin : le « ? » ouvre l\'aide qui rejoue le guide', (
    tester,
  ) async {
    final controller = await _pump(tester, helpClubId: 'c1');
    await tester.tap(find.byTooltip(AppCopy.guide.helpTooltip));
    await tester.pumpAndSettle();
    expect(find.text(AppCopy.guide.helpTitle), findsOneWidget);
    await tester.tap(find.text(AppCopy.guide.replayGuide));
    await tester.pumpAndSettle();
    expect(controller.calls, ['start:c1:true']);
    expect(find.text(AppCopy.guide.helpTitle), findsNothing);
  });

  testWidgets('non-admin : pas de bouton d\'aide', (tester) async {
    await _pump(tester, helpClubId: null);
    expect(find.byTooltip(AppCopy.guide.helpTooltip), findsNothing);
  });
}
