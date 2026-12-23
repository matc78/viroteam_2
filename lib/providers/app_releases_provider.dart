import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/models/app_release.dart';
import 'package:viro_team_v2/services/app_release_notes_service.dart';

/// Nouveautés version par version, la plus récente d'abord.
final appReleasesProvider = FutureProvider<List<AppRelease>>(
  (ref) => AppReleaseNotesService().loadReleases(),
);
