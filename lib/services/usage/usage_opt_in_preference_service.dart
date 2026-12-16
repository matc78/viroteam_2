import 'package:shared_preferences/shared_preferences.dart';

/// Mémoire locale (par appareil et par compte) de la feuille d'opt-in des
/// stats d'usage : une fois montrée, que l'utilisateur ait accepté ou
/// refusé, elle ne se rouvre plus jamais (le réglage reste dans la
/// confidentialité).
class UsageOptInPreferenceService {
  UsageOptInPreferenceService({SharedPreferences? preferences})
    : _preferences = preferences;

  SharedPreferences? _preferences;

  static const String _prefsKeyPrefix = 'usage_opt_in_asked_v1_';

  Future<SharedPreferences> _prefs() async {
    return _preferences ??= await SharedPreferences.getInstance();
  }

  /// `true` si la feuille a déjà été montrée au compte [uid].
  Future<bool> wasAsked(String uid) async {
    final prefs = await _prefs();
    return prefs.getBool('$_prefsKeyPrefix$uid') ?? false;
  }

  /// Retient que la feuille a été montrée au compte [uid].
  Future<void> markAsked(String uid) async {
    final prefs = await _prefs();
    await prefs.setBool('$_prefsKeyPrefix$uid', true);
  }
}
