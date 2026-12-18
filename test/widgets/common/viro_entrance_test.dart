import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/widgets/common/viro_entrance.dart';

double _opacity(WidgetTester tester) => tester
    .widget<FadeTransition>(
      find.descendant(
        of: find.byType(ViroEntrance),
        matching: find.byType(FadeTransition),
      ),
    )
    .opacity
    .value;

void main() {
  testWidgets('play : invisible puis visible', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: ViroEntrance(order: 2, play: true, child: Text('bloc'))),
    );
    expect(_opacity(tester), 0);
    await tester.pumpAndSettle();
    expect(_opacity(tester), 1);
  });

  testWidgets('sans play : visible dès la première image', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: ViroEntrance(order: 2, play: false, child: Text('bloc'))),
    );
    expect(_opacity(tester), 1);
  });

  testWidgets('animations réduites : visible dès la première image', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: ViroEntrance(order: 0, play: true, child: Text('bloc')),
        ),
      ),
    );
    expect(_opacity(tester), 1);
  });

  testWidgets('play qui passe à faux en cours : l’arrivée va à son terme', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: ViroEntrance(order: 0, play: true, child: Text('bloc'))),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(
      const MaterialApp(home: ViroEntrance(order: 0, play: false, child: Text('bloc'))),
    );
    expect(_opacity(tester), lessThan(1));
    await tester.pumpAndSettle();
    expect(_opacity(tester), 1);
  });
}
