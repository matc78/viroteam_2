import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/widgets/common/viro_floating_icon_button.dart';

Future<void> _pump(WidgetTester tester, Color accent, ThemeData theme) =>
    tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: Center(
            child: ViroFloatingActionButton(
              icon: ViroIcons.add,
              label: 'Créer une équipe',
              accentColor: accent,
              onPressed: () {},
            ),
          ),
        ),
      ),
    );

Color? _labelColor(WidgetTester tester) =>
    tester.widget<Text>(find.text('Créer une équipe')).style?.color;

void main() {
  testWidgets('couleur de club claire : texte sombre, lisible', (tester) async {
    await _pump(tester, ViroColors.white, ViroTheme.dark);
    expect(_labelColor(tester), isNot(ViroColors.white));
  });

  testWidgets('couleur de club foncée : texte blanc', (tester) async {
    await _pump(tester, const Color(0xFF1E3A8A), ViroTheme.light);
    expect(_labelColor(tester), ViroColors.white);
  });
}
