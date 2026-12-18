import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/widgets/lists/club_season_summary_list_tile.dart';

void main() {
  testWidgets('ClubSeasonSummaryListTile : titre et détail', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ViroTheme.light,
        home: Scaffold(
          body: ClubSeasonSummaryListTile(
            icon: ViroIcons.lockerShirt,
            title: '92 %',
            detail: 'de présence · 4e de l’équipe',
          ),
        ),
      ),
    );
    expect(find.text('92 %'), findsOneWidget);
    expect(find.text('de présence · 4e de l’équipe'), findsOneWidget);
  });
}
