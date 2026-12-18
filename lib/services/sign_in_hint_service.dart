import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:viro_team_v2/models/sign_in_hint.dart';

/// Persistance locale de la dernière méthode de connexion ([SignInHint]).
///
/// Survit à une déconnexion (c'est le but) : l'écran Bienvenue s'en sert
/// pour proposer de se reconnecter avec la même méthode.
class SignInHintService {
  SignInHintService({SharedPreferences? preferences})
      : _preferences = preferences;

  SharedPreferences? _preferences;

  static const String _prefsKey = 'last_sign_in_hint_v1';

  Future<SharedPreferences> _prefs() async {
    return _preferences ??= await SharedPreferences.getInstance();
  }

  /// Souvenir enregistré, lu de façon synchrone quand les préférences ont été
  /// préchargées au démarrage ; `null` sinon, si absent ou illisible.
  SignInHint? readSync() {
    final stored = _preferences?.getString(_prefsKey);
    if (stored == null) return null;
    try {
      return SignInHint.fromJson(jsonDecode(stored));
    } catch (_) {
      return null;
    }
  }

  /// Enregistre [hint]. Best-effort : un échec d'écriture ne bloque rien.
  Future<void> write(SignInHint hint) async {
    try {
      final prefs = await _prefs();
      await prefs.setString(_prefsKey, jsonEncode(hint.toJson()));
    } catch (error) {
      debugPrint('SignInHintService.write: $error');
    }
  }

  /// Oublie le souvenir (« Ce n'est pas toi ? », suppression du compte).
  Future<void> clear() async {
    try {
      final prefs = await _prefs();
      await prefs.remove(_prefsKey);
    } catch (error) {
      debugPrint('SignInHintService.clear: $error');
    }
  }
}
