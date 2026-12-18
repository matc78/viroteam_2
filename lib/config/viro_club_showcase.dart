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
  /// Hauteur d'une carte de match (à l'échelle du texte 1) : noms et
  /// équipe sur deux lignes au plus.
  static const double matchCardHeight = 152;

  /// Part de la largeur occupée par une carte (les voisines dépassent).
  static const double matchViewportFraction = 0.82;

  /// Rayon d'une carte de match.
  static const double matchCardRadius = 24;

  /// Blason (logo ou initiales) d'une équipe sur la carte.
  static const double matchCrestSize = 32;

  /// Anneau autour du blason du club.
  static const double matchCrestRing = 2;

  /// Heure de début, en gros.
  static const double matchTimeSize = 22;

  /// Marge verticale intérieure d'une carte de match.
  static const double matchCardVerticalPadding = 12;

  /// Points de l'indicateur de page.
  static const double dotSize = 6;
  static const double dotActiveWidth = 18;

  /// Au-delà de ce nombre de cartes, un compteur « 3/24 » remplace les points.
  static const int maxPageDots = 8;

  // --- Sélecteur de périmètre ---
  static const double segmentHeight = 44;
  static const double segmentRadius = 12;
  static const double segmentLabelSize = 13;

  /// Écart entre deux pastilles de périmètre.
  static const double segmentGap = 8;

  /// Opacité du contour accent de la pastille active.
  static const double segmentActiveBorderAlpha = 0.45;

  // --- Carte perso ---
  static const double cardAvatarSize = 52;
  static const double cardStatSize = 24;

  // --- Podium ---
  static const double podiumFirstAvatar = 48;
  static const double podiumAvatar = 40;

  /// Anneau de médaille (et liseré de surface) autour des avatars du podium.
  static const double podiumRing = 3;

  /// Hauteur des marches : or, argent, bronze (podium compact).
  static const List<double> podiumStepHeights = [56, 42, 32];
  static const double podiumStepRadius = 12;
  static const double podiumNumberSize = 20;
  static const double podiumCrownSize = 18;

  // --- Fiche club à plat : en-tête compact, bande d'équipe, têtes d'affiche ---
  /// Logo de l'en-tête compact (à gauche du nom).
  static const double compactLogoSize = 54;

  /// Hauteur de l'en-tête compact : au-delà, la barre se replie.
  static const double compactHeaderExtent = 72;

  /// Logo de la barre repliée.
  static const double collapsedLogoSize = 24;

  /// Nom du club dans l'en-tête compact.
  static const double compactClubNameSize = 20;

  /// Chiffres de la bande d'équipe.
  static const double bandStatSize = 22;

  /// Hauteur d'une page de la bande (chiffres et prochain match compris).
  static const double bandPageHeight = 154;

  /// Avatar d'une tête d'affiche et épaisseur de son anneau.
  static const double headlinerAvatar = 44;
  static const double headlinerRing = 2;

  /// Largeur d'une tête d'affiche (avatar et légendes).
  static const double headlinerWidth = 80;

  /// Ex aequo en tête : mini-avatars groupés dans le rond de l'avatar
  /// (taille, liseré de surface, retrait depuis le bord), au plus
  /// [headlinerTieMax] pastilles (la dernière devient « +n » au-delà).
  static const double headlinerTieAvatar = 24;
  static const double headlinerTieOutline = 1.5;
  static const double headlinerTieInset = 2;
  static const int headlinerTieMax = 3;

  /// Filet de séparation entre sections.
  static const double sectionRule = 1;

  // --- Trophées et classement ---
  static const double trophyIconTile = 48;
  static const double trophyIconRadius = 16;
  static const double trophyIconSize = 24;
  static const double trophyAvatar = 36;
  static const double rankingAvatar = 40;
  static const double rankingBarHeight = 6;
  static const double rankingPositionWidth = 24;
  static const double rankingRowRadius = 16;

  // --- Le doigt d'or (clicker) ---
  /// Côté de la cible carrée à taper (bien au-delà de la cible tactile
  /// minimale) et son arrondi.
  static const double clickerTargetSize = 240;
  static const double clickerTargetRadius = 36;

  /// Chiffre du compte à rebours.
  static const double clickerCountdownSize = 72;

  /// Score affiché pendant et après la partie.
  static const double clickerScoreSize = 44;

  /// Échelle de départ d'un nouveau chiffre du compteur de taps.
  static const double clickerCountPopScale = 0.8;

  /// Poignée (décorative) de la feuille du jeu, non glissable.
  static const double clickerHandleWidth = 32;
  static const double clickerHandleHeight = 4;

  /// Hauteur réservée à la zone de jeu (évite les sauts entre étapes).
  static const double clickerStageHeight = 360;

  // --- Menu en surimpression ---
  /// Flou du voile derrière le panneau.
  static const double menuVeilBlur = 8;

  /// Flou du verre du panneau.
  static const double menuPanelBlur = 16;

  /// Largeur maximale du panneau.
  static const double menuPanelMaxWidth = 320;

  /// Rayon du panneau en verre.
  static const double menuPanelRadius = 24;

  /// Opacité du fond du panneau (surface de la palette).
  static const double menuPanelOpacity = 0.92;

  /// Opacité du voile derrière le panneau.
  static const double menuVeilOpacity = 0.28;

  /// Écart entre le bouton et le panneau.
  static const double menuPanelGap = 12;

  /// Marge haute minimale gardée libre au-dessus du panneau.
  static const double menuPanelTopMargin = 24;

  /// Hauteur approximative du bouton flottant (pour ancrer le panneau).
  static const double menuButtonExtent = 52;

  /// Pastille d'icône d'une entrée.
  static const double menuEntryIconTile = 36;
  static const double menuEntryIconSize = 20;
  static const double menuEntryIconRadius = 12;

  /// Part de tour du pivot du bouton (le burger devient ×).
  static const double menuButtonTurns = 0.25;
}
