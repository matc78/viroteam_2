import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/widgets/common/viro_filter_chip.dart';
import 'package:viro_team_v2/widgets/common/viro_team_category_dot.dart';

void main() {
  testWidgets('ViroFilterChip relaie la sélection', (tester) async {
    bool? selectedValue;
    await tester.pumpWidget(
      MaterialApp(
        theme: ViroTheme.light,
        home: Scaffold(
          body: ViroFilterChip(
            label: 'Joueurs',
            selected: false,
            onSelected: (value) => selectedValue = value,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Joueurs'));
    expect(selectedValue, isTrue);
  });

  testWidgets('ViroTeamCategoryDot a une taille unique', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(child: ViroTeamCategoryDot(color: ViroColors.sportGreen)),
        ),
      ),
    );

    expect(
      tester.getSize(find.byType(ViroTeamCategoryDot)),
      const Size.square(ViroTeamCategoryDot.size),
    );
  });
}
