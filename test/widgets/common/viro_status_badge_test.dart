import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/widgets/common/viro_status_badge.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget badge) => tester.pumpWidget(
        MaterialApp(
          theme: ViroTheme.light,
          home: Scaffold(body: Center(child: badge)),
        ),
      );

  testWidgets('ViroStatusBadge affiche son libellé en pilule teintée', (
    tester,
  ) async {
    await pump(
      tester,
      const ViroStatusBadge(label: 'En retard', tone: ViroStatusTone.danger),
    );

    expect(find.text('En retard'), findsOneWidget);
    final container = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(ViroStatusBadge),
            matching: find.byType(Container),
          )
          .first,
    );
    final decoration = container.decoration! as BoxDecoration;
    expect(decoration.gradient, isNull);
    expect(decoration.boxShadow, isNull);
  });

  test('chaque ton a sa propre couleur de texte', () {
    final palette = ViroPalette.light;
    final foregrounds = {
      for (final tone in ViroStatusTone.values)
        ViroStatusBadge.colorsFor(tone, palette).foreground,
    };
    expect(foregrounds.length, ViroStatusTone.values.length);
  });

  testWidgets('ViroStatusBadge : pastille et icône optionnelles', (
    tester,
  ) async {
    await pump(
      tester,
      ViroStatusBadge(
        label: 'FFVB',
        tone: ViroStatusTone.info,
        dot: true,
        icon: ViroIcons.trophyOutline,
        compact: true,
      ),
    );

    expect(find.text('FFVB'), findsOneWidget);
    expect(find.byType(ViroIcon), findsOneWidget);
  });
}
