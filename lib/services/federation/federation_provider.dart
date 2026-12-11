import 'package:viro_team_v2/utils/sport_emoji.dart';

/// Fournisseur de données fédérales synchronisable pour un club.
enum FederationProvider {
  ffvb('ffvb', 'FFVB'),
  ffhb('ffhb', 'FFHandball'),
  ffr('ffr', 'FFR');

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
    if (key.contains('rugby')) return FederationProvider.ffr;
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

  /// `true` si un match nul est possible (hand, rugby).
  bool get allowsDraws =>
      this == FederationProvider.ffhb || this == FederationProvider.ffr;

  /// `true` si le classement porte des bonus offensifs / défensifs (rugby).
  bool get hasBonusPoints => this == FederationProvider.ffr;

  /// `true` si la synchro importe les lieux des matchs.
  bool get providesVenues => this != FederationProvider.ffr;

  /// `true` si la synchro importe tout le calendrier de la poule (volley, rugby).
  bool get hasFullPoolCalendar =>
      this == FederationProvider.ffvb || this == FederationProvider.ffr;

  static final RegExp _ffhbPath = RegExp(
    r'^/competitions/saison-\d{4}-\d{4}-\d+/(departemental|regional|national)/'
    r'[a-z0-9-]+-\d+/poule-\d+(/(journee-\d+|classements))?/?$',
  );

  /// Même chemin que `FFR_PATH` côté Functions (`ffrUrl.ts`).
  /// Segment (ligue / compétition / phase) : pas de préfixe `match`.
  static final RegExp _ffrPath = RegExp(
    r'^/(?:regionales/((?!match)[a-z0-9-]+)|nationales)/((?!match)[a-z0-9-]+)/'
    r'((?!match)[a-z0-9-]+?)-(\d+)(?:/(\d+))?(?:/(?:classements|calendrier-resultats))?/?$',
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
      case FederationProvider.ffr:
        return host == 'monclubhouse.ffr.fr' && _ffrPath.hasMatch(uri.path);
    }
  }
}
