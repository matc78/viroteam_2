import 'package:viro_team_v2/config/viro_spacing.dart';

/// Dimensions des écrans de classement FFVB (classement de poule, saison
/// d'une équipe, sélecteur club / équipe).
abstract final class ViroStandings {
  /// Bande de classement défilante de la home : hauteur (à l'échelle du
  /// texte), écart avec l'app bar, liseré haut et bas, halo en sombre, biais
  /// des blocs (angle en radians, ≈ 18°), marge intérieure d'un bloc, tailles
  /// du nom, du rang et de la flèche.
  static const double bandHeight = 28;
  static const double bandTopGap = ViroSpacing.xs;
  static const double bandBorderWidth = 1.5;
  static const double bandGlowBlur = 14;
  static const double bandSkew = 0.314;
  static const double bandBlockPadding = 18;
  static const double bandLabelSize = 12;
  static const double bandRankSize = 14;
  static const double bandMovementIcon = 12;

  /// Recouvrement de deux blocs voisins (pas de filet entre les biais) et
  /// départ du défilement, au-delà du bord en biais du premier bloc.
  static const double bandBlockOverlap = 1;
  static const double bandScrollStart = 20;

  /// Écart entre la barre des clubs et les segments d'équipe.
  static const double switcherGap = ViroSpacing.md - ViroSpacing.xs;

  /// Trait d'accent devant un titre de section.
  static const double sectionBarWidth = 4;
  static const double sectionBarHeight = 16;
  static const double sectionBarRadius = 2;

  /// Médaille de rang de la carte héro de la saison.
  static const double heroBadge = 52;

  /// Pastille V / D de la forme récente (et son ombre).
  static const double formChip = 24;
  static const double formChipShadowBlur = 6;
  static const double formChipShadowOffsetY = 2;

  /// Anneau autour de la pastille du dernier match : épaisseur et écart.
  static const double formLastRingWidth = 2;
  static const double formLastRingGap = 2;

  /// Pastille d'évolution du rang (classement de la semaine), à gauche de la
  /// tuile : diamètre et taille de la flèche.
  static const double movementBadge = 24;
  static const double movementIcon = 15;

  /// Marge à gauche des tuiles qui accueille la pastille d'évolution.
  static const double movementGutter = movementBadge + ViroSpacing.sm;

  /// Marge gauche de la liste quand la colonne d'évolution est affichée
  /// (réduite pour ne pas trop rétrécir les tuiles).
  static const double movementListInset = ViroSpacing.sm;

  /// Cadre de l'équipe du joueur : épaisseur, halo (opacité max, flou,
  /// étalement) et intensité au repos après les respirations.
  static const double myTeamBorderWidth = 2;
  static const double myTeamGlowAlpha = 0.55;
  static const double myTeamGlowBlur = 16;
  static const double myTeamGlowSpread = 2;
  static const double myTeamGlowRest = 0.45;

  /// Satellite « +n » des points : décalage depuis le coin haut droit de la
  /// tuile (centré sur la colonne des points) et arrondi de pilule.
  static const double pointsGainTop = -8;
  static const double pointsGainRight = 10;
  static const double pointsGainRadius = 999;

  /// Marge intérieure des tuiles de stats (bilan, sets, points, dom./ext.).
  static const double statTilePadding = ViroSpacing.sm + 2;

  /// Écart entre le libellé d'une stat et sa valeur.
  static const double statLabelGap = 2;

  /// Jauge pour / contre : hauteur et écart entre les deux parts.
  static const double ratioBarHeight = 5;
  static const double ratioBarGap = 2;

  /// Pastilles de répartition des scores (« 3-0 ×1 ») : écart et marge
  /// verticale.
  static const double breakdownSpacing = ViroSpacing.xs + 2;
  static const double breakdownChipVerticalPadding = 3;

  /// Pastille d'icône domicile / extérieur.
  static const double sideIconBox = 32;
  static const double sideIcon = 16;

  /// Icône de salle.
  static const double venueIcon = 18;
}
