import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/widgets/common/viro_count_up.dart';

void main() {
  testWidgets('compte jusqu\'à la valeur, suffixe compris', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: ViroCountUp(value: 87, suffix: ' %')),
    );
    expect(find.text('0 %'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('87 %'), findsOneWidget);
  });

  testWidgets('animations réduites : valeur finale dès la première image', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: ViroCountUp(value: 18),
        ),
      ),
    );
    expect(find.text('18'), findsOneWidget);
  });

  testWidgets('nouvelle valeur : recompte', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ViroCountUp(value: 5)));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const MaterialApp(home: ViroCountUp(value: 9)));
    await tester.pumpAndSettle();
    expect(find.text('9'), findsOneWidget);
  });
}
