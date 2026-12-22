import 'package:viro_team_v2/constants/firestore_fields.dart';

/// Vrai si les documents `users/{uid}` [previous] et [next] sont identiques
/// hors avancement des guides (`guides`). Sert à ne pas rediffuser le profil
/// (et recharger l'accueil) à chaque étape du guide de lancement.
bool sameUserProfileIgnoringGuides(
  Map<String, dynamic>? previous,
  Map<String, dynamic>? next,
) {
  if (previous == null || next == null) return previous == next;
  Map<String, dynamic> withoutGuides(Map<String, dynamic> data) =>
      Map.of(data)..remove(FirestoreFields.guides);
  return _deepEquals(withoutGuides(previous), withoutGuides(next));
}

bool _deepEquals(Object? a, Object? b) {
  if (a is Map && b is Map) {
    if (a.length != b.length) return false;
    for (final key in a.keys) {
      if (!b.containsKey(key) || !_deepEquals(a[key], b[key])) return false;
    }
    return true;
  }
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!_deepEquals(a[i], b[i])) return false;
    }
    return true;
  }
  return a == b;
}
