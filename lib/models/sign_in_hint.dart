/// Méthode utilisée pour la dernière connexion sur cet appareil.
enum SignInMethod { google, apple, password }

/// Souvenir local de la dernière connexion : méthode + e-mail.
///
/// Sert uniquement d'indice d'affichage sur l'écran Bienvenue après une
/// déconnexion ; ne connecte jamais personne.
class SignInHint {
  const SignInHint({required this.method, this.email});

  final SignInMethod method;
  final String? email;

  static const _appleRelayDomain = 'privaterelay.appleid.com';

  /// Ordre de priorité quand un compte a plusieurs fournisseurs liés.
  static const _providerPriority = <String, SignInMethod>{
    'google.com': SignInMethod.google,
    'apple.com': SignInMethod.apple,
    'password': SignInMethod.password,
  };

  /// E-mail masqué pour l'affichage (`ch•••@gmail.com`) ; `null` sans e-mail
  /// ou pour une adresse relais Apple (illisible pour l'utilisateur).
  String? get maskedEmail {
    final value = email?.trim() ?? '';
    final at = value.indexOf('@');
    if (at <= 0) return null;
    final local = value.substring(0, at);
    final domain = value.substring(at + 1);
    if (domain.toLowerCase() == _appleRelayDomain) return null;
    final kept = local.length >= 3 ? local.substring(0, 2) : local.substring(0, 1);
    return '$kept•••@$domain';
  }

  /// Déduit le souvenir des fournisseurs Firebase d'un compte
  /// ([providerIds] = `providerData[].providerId`), Google > Apple > mot de
  /// passe. Retourne `null` si aucun fournisseur connu.
  static SignInHint? fromProviders({
    required List<String> providerIds,
    String? email,
  }) {
    for (final entry in _providerPriority.entries) {
      if (providerIds.contains(entry.key)) {
        final normalized = email?.trim().toLowerCase();
        return SignInHint(
          method: entry.value,
          email: normalized == null || normalized.isEmpty ? null : normalized,
        );
      }
    }
    return null;
  }

  /// Forme stockée dans les préférences.
  Map<String, String> toJson() => {
        'method': method.name,
        'email': ?email,
      };

  /// Relit une forme stockée ; `null` si illisible ou méthode inconnue.
  static SignInHint? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final methodName = raw['method'];
    final email = raw['email'];
    for (final method in SignInMethod.values) {
      if (method.name == methodName) {
        return SignInHint(method: method, email: email is String ? email : null);
      }
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is SignInHint && other.method == method && other.email == email;

  @override
  int get hashCode => Object.hash(method, email);
}
