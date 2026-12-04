import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/widgets/common/viro_count_badge.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget badge) => tester.pumpWidget(
        MaterialApp(
          theme: ViroTheme.light,
          home: Scaffold(body: Center(child: badge)),
        ),
      );

  test('plafond « 99+ »', () {
    expect(ViroCountBadge.labelFor(7), '7');
    expect(ViroCountBadge.labelFor(99), '99');
    expect(ViroCountBadge.labelFor(100), '99+');
  });

  testWidgets('ViroCountBadge : bleu de marque par défaut', (tester) async {
    await pump(tester, const ViroCountBadge(count: 3));

    expect(find.text('3'), findsOneWidget);
    final palette = ViroPalette.light;
    final container = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(ViroCountBadge),
            matching: find.byType(Container),
          )
          .first,
    );
    expect((container.decoration! as BoxDecoration).color, palette.accentFill);
  });

  testWidgets('ViroCountBadge danger : rouge, libellé accessible', (
    tester,
  ) async {
    await pump(
      tester,
      const ViroCountBadge(
        count: 2,
        tone: ViroCountTone.danger,
        semanticLabel: '2 en retard',
      ),
    );

    final container = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(ViroCountBadge),
            matching: find.byType(Container),
          )
          .first,
    );
    expect((container.decoration! as BoxDecoration).color, ViroColors.error);
    expect(find.bySemanticsLabel('2 en retard'), findsOneWidget);
  });
}
