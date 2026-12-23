import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/widgets/guide/viro_guide_overlay.dart';
import 'package:viro_team_v2/widgets/guide/viro_guide_spotlight.dart';
import 'package:viro_team_v2/widgets/guide/viro_guide_target.dart';

const _hole = Rect.fromLTWH(20, 100, 120, 48);

/// Écran avec un bouton sous le trou et un autre hors du trou, l'overlay
/// posé au-dessus (comme l'hôte au-dessus du Navigator).
Widget _harness({
  required VoidCallback onInside,
  required VoidCallback onOutside,
  Rect? hole = _hole,
  VoidCallback? onSkip,
  VoidCallback? onExit,
}) {
  return MaterialApp(
    theme: ViroTheme.light,
    home: Stack(
      children: [
        Scaffold(
          body: Stack(
            children: [
              Positioned.fromRect(
                rect: _hole,
                child: ElevatedButton(
                  onPressed: onInside,
                  child: const Text('dedans'),
                ),
              ),
              Positioned(
                left: 20,
                top: 400,
                width: 120,
                height: 48,
                child: ElevatedButton(
                  onPressed: onOutside,
                  child: const Text('dehors'),
                ),
              ),
            ],
          ),
        ),
        ViroGuideOverlay(
          hole: hole,
          title: 'Titre',
          body: 'Corps',
          skipLabel: 'Passer',
          exitLabel: 'Quitter',
          onSkipStep: onSkip ?? () {},
          onExit: onExit ?? () {},
          stepIndex: 1,
          stepCount: 6,
        ),
      ],
    ),
  );
}

void main() {
  testWidgets('le tap dans le trou atteint le vrai bouton', (tester) async {
    var inside = 0;
    var outside = 0;
    await tester.pumpWidget(
      _harness(onInside: () => inside++, onOutside: () => outside++),
    );
    await tester.tapAt(_hole.center);
    await tester.pump();
    expect(inside, 1);
  });

  testWidgets('la marge éclairée autour de la cible n\'est pas cliquable', (
    tester,
  ) async {
    await tester.pumpWidget(_harness(onInside: () {}, onOutside: () {}));
    final spotlight = tester.widget<ViroGuideSpotlight>(
      find.byType(ViroGuideSpotlight),
    );
    expect(spotlight.tapArea, _hole);
    expect(spotlight.hole!.width, greaterThan(_hole.width));
  });

  testWidgets('le tap hors du trou est absorbé par le voile', (tester) async {
    var outside = 0;
    await tester.pumpWidget(
      _harness(onInside: () {}, onOutside: () => outside++),
    );
    await tester.tapAt(const Offset(80, 424));
    await tester.pump();
    expect(outside, 0);
  });

  testWidgets('Passer et Quitter appellent leurs callbacks', (tester) async {
    var skipped = 0;
    var exited = 0;
    await tester.pumpWidget(
      _harness(
        onInside: () {},
        onOutside: () {},
        onSkip: () => skipped++,
        onExit: () => exited++,
      ),
    );
    await tester.tap(find.text('Passer'));
    await tester.tap(find.text('Quitter'));
    await tester.pump();
    expect(skipped, 1);
    expect(exited, 1);
    final skipSize = tester.getSize(
      find.ancestor(of: find.text('Passer'), matching: find.byType(TextButton)),
    );
    expect(skipSize.height, greaterThanOrEqualTo(ViroSpacing.minTouchTarget));
  });

  testWidgets('sans trou : bulle centrée, sans erreur', (tester) async {
    await tester.pumpWidget(
      _harness(onInside: () {}, onOutside: () {}, hole: null),
    );
    expect(find.text('Titre'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ViroGuideTarget enregistre puis retire son ancre', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ViroGuideTarget(anchorId: 'a1', child: Text('cible')),
      ),
    );
    expect(ViroGuideAnchors.instance.keyFor('a1'), isNotNull);
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    expect(ViroGuideAnchors.instance.keyFor('a1'), isNull);
  });
}
