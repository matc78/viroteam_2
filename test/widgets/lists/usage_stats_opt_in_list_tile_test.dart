import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/widgets/lists/usage_stats_opt_in_list_tile.dart';

Widget _host(UsageStatsOptInListTile tile) => MaterialApp(
  theme: ViroTheme.light,
  home: Scaffold(body: tile),
);

void main() {
  final copy = AppCopy.clubLocker;

  testWidgets('état, bascule et libellé sémantique', (tester) async {
    final semantics = tester.ensureSemantics();
    bool? changed;
    await tester.pumpWidget(
      _host(
        UsageStatsOptInListTile(
          title: copy.usageSettingTitle,
          subtitle: copy.usageSettingSubtitle,
          value: false,
          onChanged: (next) => changed = next,
        ),
      ),
    );

    expect(find.text(copy.usageSettingTitle), findsOneWidget);
    expect(find.text(copy.usageSettingSubtitle), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    expect(
      find.bySemanticsLabel(RegExp(copy.usageSettingTitle)),
      findsWidgets,
    );

    await tester.tap(find.byType(Switch));
    expect(changed, isTrue);
    semantics.dispose();
  });

  testWidgets('désactivé : explication U15 et pas de bascule', (tester) async {
    await tester.pumpWidget(
      _host(
        UsageStatsOptInListTile(
          title: copy.usageSettingTitle,
          subtitle: copy.usageSettingSubtitle,
          value: false,
          onChanged: null,
          restrictedReason: copy.usageUnder15,
        ),
      ),
    );

    expect(find.text(copy.usageUnder15), findsOneWidget);
    expect(find.text(copy.usageSettingSubtitle), findsNothing);
    expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
  });
}
