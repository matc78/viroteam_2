import 'package:viro_team_v2/utils/sport_emoji.dart';

/// Fournisseur de données fédérales synchronisable pour un club.
enum FederationProvider {
  ffvb('ffvb', 'FFVB'),
  ffhb('ffhb', 'FFHandball');

  const FederationProvider(this.id, this.label);

  /// Identifiant stocké dans `teams/{id}.federation.provider`.
  final String id;

  /// Nom affiché à l'utilisateur.
  final String label;

  /// Fournisseur synchronisable pour le sport du club, `null` sinon.
  static FederationProvider? forSport(String? sport) {
    final key = normalizeSportKey(sport);
    if (key.contains('volley')) return FederationProvider.ffvb;
    if (key.contains('handball')) return FederationProvider.ffhb;
    return null;
  }

  /// Fournisseur d'un lien stocké (`federation.provider`), `null` si inconnu.
  static FederationProvider? fromId(String? id) {
    for (final provider in FederationProvider.values) {
      if (provider.id == id) return provider;
    }
    return null;
  }

  /// `true` si les matchs se jouent en sets (volley).
  bool get hasSets => this == FederationProvider.ffvb;

  /// `true` si un match nul est possible (hand).
  bool get allowsDraws => this == FederationProvider.ffhb;

  static final RegExp _ffhbPath = RegExp(
    r'^/competitions/saison-\d{4}-\d{4}-\d+/(departemental|regional|national)/'
    r'[a-z0-9-]+-\d+/poule-\d+(/(journee-\d+|classements))?/?$',
  );

  /// Contrôle local rapide d'un lien collé (le serveur revalide).
  bool looksLikePoolLink(String value) {
    final uri = Uri.tryParse(value.trim());
    if (uri == null) return false;
    final host = uri.host.toLowerCase();
    switch (this) {
      case FederationProvider.ffvb:
        return host.endsWith('ffvbbeach.org') &&
            uri.path.endsWith('vbspo_calendrier.php');
      case FederationProvider.ffhb:
        return (host == 'www.ffhandball.fr' || host == 'ffhandball.fr') &&
            _ffhbPath.hasMatch(uri.path);
    }
  }
}
