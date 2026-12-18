import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/widgets/common/viro_scaffold.dart';

Widget _app({required bool collapsed, bool feeUrgent = false}) {
  return MaterialApp(
    home: FeeDeadlineBackground(
      active: feeUrgent,
      child: ViroScaffold(
        appBar: ViroAppBar(
          collapsed: collapsed,
          collapsedTitle: const Text('AS Viroflay'),
        ),
        body: const SizedBox.expand(),
      ),
    ),
  );
}

double _titleOpacity(WidgetTester tester) => tester
    .widget<AnimatedOpacity>(
      find.ancestor(
        of: find.text('AS Viroflay'),
        matching: find.byType(AnimatedOpacity),
      ),
    )
    .opacity;

BoxDecoration _barDecoration(WidgetTester tester) =>
    tester
            .widget<AnimatedContainer>(find.byKey(ViroAppBar.collapseBackgroundKey))
            .decoration!
        as BoxDecoration;

void main() {
  testWidgets('dépliée : titre replié invisible, fond transparent', (
    tester,
  ) async {
    await tester.pumpWidget(_app(collapsed: false));
    await tester.pumpAndSettle();
    expect(_titleOpacity(tester), 0);
    expect(_barDecoration(tester).color, Colors.transparent);
  });

  testWidgets('repliée : titre visible, fond opaque du scaffold et filet', (
    tester,
  ) async {
    await tester.pumpWidget(_app(collapsed: true));
    await tester.pumpAndSettle();
    expect(_titleOpacity(tester), 1);
    final context = tester.element(find.byType(ViroAppBar));
    final decoration = _barDecoration(tester);
    expect(decoration.color, ViroScaffold.backgroundOf(context));
    expect(decoration.color!.a, 1);
    expect((decoration.border! as Border).bottom.width, 1);
  });

  testWidgets('échéance de cotisation : la barre repliée prend la teinte', (
    tester,
  ) async {
    await tester.pumpWidget(_app(collapsed: true, feeUrgent: true));
    await tester.pumpAndSettle();
    final normal = ViroScaffold.backgroundOf(
      tester.element(find.byType(Scaffold)),
    );
    await tester.pumpWidget(_app(collapsed: true));
    await tester.pumpAndSettle();
    expect(
      normal,
      isNot(ViroScaffold.backgroundOf(tester.element(find.byType(Scaffold)))),
    );
  });
}
