import 'package:shared_preferences/shared_preferences.dart';

/// Réglages locaux (appareil) de l'écran de compo de match.
class LineupPreferenceService {
  LineupPreferenceService({SharedPreferences? preferences})
    : _preferences = preferences;

  SharedPreferences? _preferences;

  static const String _skipClearConfirmKey = 'lineup_skip_clear_confirm_v1';

  Future<SharedPreferences> _prefs() async {
    return _preferences ??= await SharedPreferences.getInstance();
  }

  /// Vrai si le coach a choisi d'effacer sa compo sans confirmation.
  Future<bool> skipClearConfirm() async {
    final prefs = await _prefs();
    return prefs.getBool(_skipClearConfirmKey) ?? false;
  }

  /// Retient (ou oublie) le choix « ne plus demander » avant d'effacer.
  Future<void> setSkipClearConfirm(bool skip) async {
    final prefs = await _prefs();
    await prefs.setBool(_skipClearConfirmKey, skip);
  }
}
