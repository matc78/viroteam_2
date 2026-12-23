import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/project_config.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/models/app_release.dart';
import 'package:viro_team_v2/widgets/lists/app_release_list_tile.dart';

Future<void> _pump(WidgetTester tester, String version) => tester.pumpWidget(
  MaterialApp(
    theme: ViroTheme.light,
    home: Scaffold(
      body: AppReleaseListTile(
        release: AppRelease(version: version, changes: const ['Un', 'Deux']),
      ),
    ),
  ),
);

void main() {
  testWidgets('version passée : toutes ses nouveautés, sans pastille', (
    tester,
  ) async {
    await _pump(tester, '1.0.0');
    expect(find.text(AppCopy.manual.releaseVersion('1.0.0')), findsOneWidget);
    expect(find.text('Un'), findsOneWidget);
    expect(find.text('Deux'), findsOneWidget);
    expect(find.text(AppCopy.manual.currentRelease), findsNothing);
  });

  testWidgets('version installée : pastille Actuelle', (tester) async {
    await _pump(tester, ProjectConfig.appVersionName);
    expect(find.text(AppCopy.manual.currentRelease), findsOneWidget);
  });
}
