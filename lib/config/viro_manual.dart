/// Dimensions du mode d'emploi (`lib/features/manual/`).
abstract final class ViroManual {
  /// Largeur / hauteur d'une capture (sortie de
  /// `tool/build_manual_captures.mjs`).
  static const double captureAspectRatio = 1080 / 2234;

  /// Arrondi du cadre « écran de téléphone » et épaisseur de son contour.
  static const double captureRadius = 20;
  static const double captureBorder = 2;

  /// Largeur de décodage des captures en grand (pixels de l'image).
  static const int captureDecodeWidth = 720;

  /// Contour de la zone à toucher sur une capture.
  static const double highlightBorder = 3;
  static const double highlightRadius = 8;

  /// Teinte de rubrique posée sur le fond des cartes.
  static const double tintOpacity = 0.14;

  /// Vignette de la carte « À la une ».
  static const double featuredThumbWidth = 104;
  static const double featuredThumbHeight = 136;

  /// Vignette d'une tuile de fiche.
  static const double tileThumbWidth = 56;
  static const double tileThumbHeight = 72;

  /// Cartes du carrousel « Les plus utiles ».
  static const double usefulCardWidth = 148;
  static const double usefulThumbHeight = 140;

  /// Cartes du carrousel « Quoi de neuf » et puce d'une nouveauté.
  static const double releaseCardWidth = 220;
  static const double releaseBulletSize = 6;

  /// Logo d'un club sur son bouton « Y aller ».
  static const double clubLogoSize = 28;

  /// Icône d'une rubrique.
  static const double categoryIconSize = 26;

  /// Part de la largeur prise par une étape : les voisines dépassent.
  static const double slideFraction = 0.64;

  /// Part max de la hauteur d'écran prise par la capture.
  static const double slideMaxHeightFraction = 0.6;

  /// Opacité d'une étape voisine.
  static const double slideInactiveOpacity = 0.45;

  /// Pastille du numéro d'étape et points de position.
  static const double stepNumberSize = 26;
  static const double dotSize = 8;

  /// Pause de saisie avant de compter une recherche sans résultat.
  static const Duration searchSettle = Duration(milliseconds: 600);
}
