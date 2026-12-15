/// Dimensions de la fiche club « vitrine » : en-tête centré, carrousel des
/// matchs à domicile et vestiaire (maquette validée du 2026-12-15).
abstract final class ViroClubShowcase {
  // --- En-tête ---
  /// Diamètre du logo du club.
  static const double logoSize = 96;

  /// Anneau de surface autour du logo.
  static const double logoRing = 6;

  /// Taille du nom du club.
  static const double clubNameSize = 26;

  /// Titre d'une section de la page (« À domicile », « Le vestiaire »).
  static const double sectionTitleSize = 20;

  /// Titre d'un bloc du vestiaire (podium, trophées).
  static const double blockTitleSize = 18;

  // --- Carrousel des matchs à domicile ---
  /// Hauteur d'une carte de match (à l'échelle du texte 1).
  static const double matchCardHeight = 214;

  /// Part de la largeur occupée par une carte (les voisines dépassent).
  static const double matchViewportFraction = 0.82;

  /// Rayon d'une carte de match.
  static const double matchCardRadius = 24;

  /// Blason (logo ou initiales) d'une équipe sur la carte.
  static const double matchCrestSize = 46;

  /// Anneau autour du blason du club.
  static const double matchCrestRing = 3;

  /// Heure de début, en gros.
  static const double matchTimeSize = 28;

  /// Points de l'indicateur de page.
  static const double dotSize = 6;
  static const double dotActiveWidth = 18;

  // --- Sélecteur de périmètre ---
  static const double segmentHeight = 44;
  static const double segmentRadius = 12;
  static const double segmentTrackRadius = 16;
  static const double segmentLabelSize = 13;

  // --- Carte perso ---
  static const double cardAvatarSize = 52;
  static const double cardStatSize = 24;

  // --- Podium ---
  static const double podiumFirstAvatar = 64;
  static const double podiumAvatar = 52;

  /// Anneau de médaille (et liseré de surface) autour des avatars du podium.
  static const double podiumRing = 3;

  /// Hauteur des marches : or, argent, bronze.
  static const List<double> podiumStepHeights = [104, 76, 56];
  static const double podiumStepRadius = 16;
  static const double podiumNumberSize = 26;
  static const double podiumCrownSize = 24;

  // --- Trophées et classement ---
  static const double trophyIconTile = 48;
  static const double trophyIconRadius = 16;
  static const double trophyIconSize = 24;
  static const double trophyAvatar = 36;
  static const double rankingAvatar = 40;
  static const double rankingBarHeight = 6;
  static const double rankingPositionWidth = 24;
  static const double rankingRowRadius = 16;
}
