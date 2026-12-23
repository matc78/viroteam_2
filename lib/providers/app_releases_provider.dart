import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/models/app_release.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/services/app_release_notes_service.dart';

/// Nouveautés version par version, la plus récente d'abord.
final appReleasesProvider = FutureProvider<List<AppRelease>>(
  (ref) => AppReleaseNotesService().loadReleases(),
);

/// Dernière version dont les nouveautés ont été vues sur l'appareil (`null` si
/// « Quoi de neuf » n'a jamais été ouvert).
class SeenReleaseNotifier extends Notifier<String?> {
  @override
  String? build() => ref.read(releaseSeenPreferenceServiceProvider).readSync();

  /// Retient [version] comme vue : les pastilles s'effacent jusqu'à la
  /// prochaine version.
  Future<void> markSeen(String version) async {
    if (state == version) return;
    state = version;
    await ref.read(releaseSeenPreferenceServiceProvider).write(version);
  }
}

final seenReleaseProvider = NotifierProvider<SeenReleaseNotifier, String?>(
  SeenReleaseNotifier.new,
);

/// `true` si la version la plus récente a des nouveautés pas encore vues :
/// pastilles du « ? », du mode d'emploi et de la première carte.
final hasUnseenReleaseProvider = Provider<bool>((ref) {
  final releases = ref.watch(appReleasesProvider).value ?? const [];
  if (releases.isEmpty) return false;
  return releases.first.version != ref.watch(seenReleaseProvider);
});
