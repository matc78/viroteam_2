import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_motion.dart';
import 'package:viro_team_v2/widgets/common/viro_swipe_switcher.dart';

Widget _host(int index, {bool reduced = false}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: Scaffold(
          body: ViroSwipeSwitcher(index: index, child: Text('page $index')),
        ),
      ),
    );

void main() {
  testWidgets('swipe en avant : l’ancienne page sort à gauche, la nouvelle '
      'arrive par la droite', (tester) async {
    await tester.pumpWidget(_host(0));
    await tester.pumpWidget(_host(1));
    await tester.pump(ViroMotion.swipeSwitch ~/ 3);
    expect(find.text('page 0'), findsOneWidget);
    expect(find.text('page 1'), findsOneWidget);
    expect(
      tester.getCenter(find.text('page 0')).dx,
      lessThan(tester.getCenter(find.text('page 1')).dx),
    );
    await tester.pumpAndSettle();
    expect(find.text('page 0'), findsNothing);
    expect(find.text('page 1'), findsOneWidget);
  });

  testWidgets('swipe en arrière : la nouvelle page arrive par la gauche', (
    tester,
  ) async {
    await tester.pumpWidget(_host(2));
    await tester.pumpWidget(_host(1));
    await tester.pump(ViroMotion.swipeSwitch ~/ 3);
    expect(
      tester.getCenter(find.text('page 1')).dx,
      lessThan(tester.getCenter(find.text('page 2')).dx),
    );
    await tester.pumpAndSettle();
  });

  testWidgets('« Réduire les animations » : bascule directe', (tester) async {
    await tester.pumpWidget(_host(0, reduced: true));
    await tester.pumpWidget(_host(1, reduced: true));
    await tester.pump();
    expect(find.text('page 0'), findsNothing);
    expect(find.text('page 1'), findsOneWidget);
  });
}
