import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/widgets/guide/viro_guide_overlay.dart';

Widget _overlay(Rect hole, {String? contextLabel}) => MaterialApp(
  theme: ViroTheme.light,
  home: ViroGuideOverlay(
    hole: hole,
    title: 'Titre',
    body: 'Corps',
    skipLabel: 'Passer',
    exitLabel: 'Quitter',
    onSkipStep: () {},
    onExit: () {},
    stepIndex: 1,
    stepCount: 8,
    contextLabel: contextLabel,
  ),
);

void main() {
  testWidgets('cible en haut : la barre Quitter / Passer reste en bas', (
    tester,
  ) async {
    await tester.pumpWidget(_overlay(const Rect.fromLTWH(20, 100, 120, 48)));
    await tester.pumpAndSettle();
    final screen = tester.getSize(find.byType(ViroGuideOverlay));
    expect(
      tester.getCenter(find.text('Quitter')).dy,
      greaterThan(screen.height / 2),
    );
  });

  testWidgets('cible en bas : la barre glisse en haut, sans chevauchement', (
    tester,
  ) async {
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    final hole = Rect.fromLTWH(20, screen.height - 70, 300, 60);
    await tester.pumpWidget(_overlay(hole));
    await tester.pumpAndSettle();
    final exit = tester.getRect(find.text('Quitter'));
    final skip = tester.getRect(find.text('Passer'));
    expect(exit.center.dy, lessThan(screen.height / 2));
    expect(exit.overlaps(hole), isFalse);
    expect(skip.overlaps(hole), isFalse);
  });

  testWidgets('le club du guide est nommé dans la bulle', (tester) async {
    await tester.pumpWidget(
      _overlay(
        const Rect.fromLTWH(20, 100, 120, 48),
        contextLabel: 'Poissy VB',
      ),
    );
    expect(find.textContaining('Poissy VB'), findsOneWidget);
  });
}
