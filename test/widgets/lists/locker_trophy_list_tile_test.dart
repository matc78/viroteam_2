import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/widgets/lists/locker_trophy_list_tile.dart';

void main() {
  testWidgets('LockerTrophyListTile : textes, libellé unique et tap', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final copy = AppCopy.clubLocker;
    final value = copy.startsValue(12);
    var tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: ViroTheme.light,
        home: Scaffold(
          body: LockerTrophyListTile(
            title: copy.startsTitle,
            subtitle: copy.startsSubtitle,
            holderName: 'Hugo',
            valueLabel: value,
            icon: ViroIcons.lockerShirt,
            toneColor: ViroColors.rolePlayer,
            onTap: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.text(copy.startsTitle), findsOneWidget);
    expect(find.text(copy.startsSubtitle), findsOneWidget);
    expect(find.text('Hugo · 12 matchs'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        copy.trophySemantics(
          copy.startsTitle,
          copy.startsSubtitle,
          'Hugo',
          value,
        ),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byType(LockerTrophyListTile));
    expect(tapped, isTrue);
    semantics.dispose();
  });
}
