import 'package:flutter/services.dart';
import 'package:viro_team_v2/models/app_release.dart';

/// Nouveautés de chaque version, lues dans les notes des stores embarquées
/// (`distribution/release-notes/X.Y.Z.txt`).
class AppReleaseNotesService {
  AppReleaseNotesService({AssetBundle? bundle})
    : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;

  static final _notesPath = RegExp(
    r'^distribution/release-notes/(\d+\.\d+\.\d+)\.txt$',
  );

  /// Toutes les versions qui ont des notes, la plus récente d'abord.
  Future<List<AppRelease>> loadReleases() async {
    final manifest = await AssetManifest.loadFromAssetBundle(_bundle);
    final releases = await Future.wait([
      for (final path in manifest.listAssets())
        if (_notesPath.firstMatch(path) case final match?)
          _bundle
              .loadString(path)
              .then((text) => AppRelease.parse(match.group(1)!, text)),
    ]);
    return releases..sort(AppRelease.compareNewestFirst);
  }
}
