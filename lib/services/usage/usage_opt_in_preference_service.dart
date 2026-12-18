import 'package:shared_preferences/shared_preferences.dart';

/// Mémoire locale (par appareil et par compte) du message « T'es dans la
/// course au plus accro » : montré une seule fois, à la première ouverture
/// du vestiaire une fois inscrit (inscription décidée par le consentement à
/// la mesure d'audience, sans demande propre).
class UsageOptInPreferenceService {
  UsageOptInPreferenceService({SharedPreferences? preferences})
    : _preferences = preferences;

  SharedPreferences? _preferences;

  static const String _prefsKeyPrefix = 'usage_race_notice_v1_';

  Future<SharedPreferences> _prefs() async {
    return _preferences ??= await SharedPreferences.getInstance();
  }

  /// `true` si le message a déjà été montré au compte [uid].
  Future<bool> wasRaceNoticeShown(String uid) async {
    final prefs = await _prefs();
    return prefs.getBool('$_prefsKeyPrefix$uid') ?? false;
  }

  /// Retient que le message a été montré au compte [uid].
  Future<void> markRaceNoticeShown(String uid) async {
    final prefs = await _prefs();
    await prefs.setBool('$_prefsKeyPrefix$uid', true);
  }
}
