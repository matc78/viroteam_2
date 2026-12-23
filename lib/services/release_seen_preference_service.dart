import 'package:shared_preferences/shared_preferences.dart';

/// Persistance locale de la dernière version dont les nouveautés ont été vues
/// (« Quoi de neuf ») sur l'appareil.
class ReleaseSeenPreferenceService {
  ReleaseSeenPreferenceService({SharedPreferences? preferences})
    : _preferences = preferences;

  SharedPreferences? _preferences;

  static const String _prefsKey = 'release_notes_seen_version_v1';

  Future<SharedPreferences> _prefs() async {
    return _preferences ??= await SharedPreferences.getInstance();
  }

  /// Dernière version vue, lue de façon synchrone quand les préférences ont
  /// été préchargées au démarrage ; `null` sinon ou si rien n'a été vu.
  String? readSync() => _preferences?.getString(_prefsKey);

  /// Enregistre [version] comme dernière version vue.
  Future<void> write(String version) async {
    final prefs = await _prefs();
    await prefs.setString(_prefsKey, version);
  }
}
