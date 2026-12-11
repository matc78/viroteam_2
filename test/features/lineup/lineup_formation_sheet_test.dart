import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_formation_sheet.dart';
import 'package:viro_team_v2/services/lineup/lineup_formations.dart';

void main() {
  testWidgets(
    'n’affiche l’effectif que s’il diffère du nombre habituel du sport',
    (tester) async {
      final formations = lineupFormationsFor(LineupSport.football);
      await tester.pumpWidget(
        MaterialApp(
          theme: ViroTheme.light,
          home: Material(
            child: LineupFormationSheet(
              formations: formations,
              selectedId: formations.first.id,
            ),
          ),
        ),
      );

      final copy = AppCopy.lineup;
      expect(find.text(copy.formationLabel('foot11_433')), findsOneWidget);
      expect(find.text(copy.formationStarters(11)), findsNothing);

      await tester.scrollUntilVisible(
        find.text(copy.formationLabel('foot8_331')),
        200,
      );
      expect(find.text(copy.formationStarters(8)), findsWidgets);
    },
  );
}
