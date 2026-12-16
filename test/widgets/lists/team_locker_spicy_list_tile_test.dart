import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/widgets/lists/team_locker_spicy_list_tile.dart';

Widget _host({required bool enabled, required ValueChanged<bool>? onChanged}) =>
    MaterialApp(
      theme: ViroTheme.light,
      home: Scaffold(
        body: TeamLockerSpicyListTile(enabled: enabled, onChanged: onChanged),
      ),
    );

void main() {
  testWidgets('coupé par défaut, la bascule renvoie true', (tester) async {
    bool? received;
    await tester.pumpWidget(
      _host(enabled: false, onChanged: (value) => received = value),
    );

    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    expect(find.text(AppCopy.clubLocker.spicyToggleTitle), findsOneWidget);

    await tester.tap(find.byType(Switch));
    expect(received, isTrue);
  });

  testWidgets('le bouton i appelle onInfo', (tester) async {
    var opened = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: ViroTheme.light,
        home: Scaffold(
          body: TeamLockerSpicyListTile(
            enabled: false,
            onChanged: (_) {},
            onInfo: () => opened = true,
          ),
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel(AppCopy.clubLocker.spicyInfoLabel));
    expect(opened, isTrue);
  });

  testWidgets('expose un libellé accessible unique', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_host(enabled: true, onChanged: (_) {}));

    expect(
      find.bySemanticsLabel(RegExp(AppCopy.clubLocker.spicyToggleTitle)),
      findsOneWidget,
    );
    handle.dispose();
  });
}
