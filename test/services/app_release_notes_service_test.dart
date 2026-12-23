import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/project_config.dart';
import 'package:viro_team_v2/models/app_release.dart';
import 'package:viro_team_v2/services/app_release_notes_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('lecture : tirets, fins de ligne Windows, ligne prolongée', () {
    final release = AppRelease.parse('2.6.1', '- Un\r\n- Deux\r\nsuite\r\n\r\n');
    expect(release.changes, ['Un', 'Deux suite']);
  });

  test('tri par numéro, pas par ordre alphabétique', () {
    final releases = [
      for (final version in ['2.2.9', '1.0.0', '2.10.0', '2.2.12'])
        AppRelease(version: version, changes: const []),
    ]..sort(AppRelease.compareNewestFirst);
    expect(
      [for (final release in releases) release.version],
      ['2.10.0', '2.2.12', '2.2.9', '1.0.0'],
    );
  });

  test('notes embarquées : de la version actuelle à la 1.0.0', () async {
    final releases = await AppReleaseNotesService().loadReleases();
    expect(releases.first.version, ProjectConfig.appVersionName);
    expect(releases.last.version, '1.0.0');
    for (final release in releases) {
      expect(release.changes, isNotEmpty, reason: release.version);
      expect(
        release.changes.join(),
        isNot(contains('\uFFFD')),
        reason: release.version,
      );
    }
  });
}
