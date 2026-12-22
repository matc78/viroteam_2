import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/manual/data/manual_catalog.dart';
import 'package:viro_team_v2/widgets/lists/manual_entry_list_tile.dart';

Future<int Function()> _pump(WidgetTester tester, String id) async {
  final entry = manualCatalog.firstWhere((entry) => entry.id == id);
  var taps = 0;
  await tester.pumpWidget(
    MaterialApp(
      theme: ViroTheme.light,
      home: Scaffold(
        body: ManualEntryListTile(entry: entry, onTap: () => taps++),
      ),
    ),
  );
  expect(find.text(entry.copy.title), findsOneWidget);
  expect(find.text(entry.copy.summary), findsOneWidget);
  return () => taps;
}

void main() {
  testWidgets('fiche ouverte aux coachs : pas de pastille, tap', (
    tester,
  ) async {
    final taps = await _pump(tester, 'sparring');
    expect(find.text(AppCopy.manual.adminBadge), findsNothing);
    await tester.tap(find.byType(ManualEntryListTile));
    await tester.pumpAndSettle();
    expect(taps(), 1);
  });

  testWidgets('fiche réservée : pastille Admin', (tester) async {
    await _pump(tester, 'fees_tracking');
    expect(find.text(AppCopy.manual.adminBadge), findsOneWidget);
  });
}
