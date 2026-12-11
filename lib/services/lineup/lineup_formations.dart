import 'package:viro_team_v2/utils/sport_emoji.dart';

/// Sport collectif dont l'app sait dessiner la compo de match.
enum LineupSport {
  /// 6 zones + libéro sur le demi-terrain de volley (écran historique).
  volleyball,

  /// Terrain de foot (à 11, à 8 ou à 5 selon la formation).
  football,

  /// Terrain de rugby (XV ou à 7).
  rugby,

  /// Terrain de hand à 7.
  handball,

  /// Terrain de basket à 5.
  basketball,
}

/// Poste d'une formation : sert au libellé court (sous le jeton), au nom
/// complet (lecteur d'écran) et au regroupement.
enum LineupPositionRole {
  // Foot.
  goalkeeper,
  leftBack,
  centreBack,
  rightBack,
  leftWingBack,
  rightWingBack,
  defensiveMidfielder,
  leftMidfielder,
  centralMidfielder,
  rightMidfielder,
  attackingMidfielder,
  leftAttackingMidfielder,
  rightAttackingMidfielder,
  leftWinger,
  rightWinger,
  striker,

  // Rugby (le numéro est le poste).
  rugbyLooseheadProp,
  rugbyHooker,
  rugbyTightheadProp,
  rugbyLock,
  rugbyBlindsideFlanker,
  rugbyOpensideFlanker,
  rugbyNumberEight,
  rugbyScrumHalf,
  rugbyFlyHalf,
  rugbyLeftWing,
  rugbyInsideCentre,
  rugbyOutsideCentre,
  rugbyRightWing,
  rugbyFullback,

  // Hand.
  handGoalkeeper,
  handLeftWing,
  handLeftBack,
  handCentreBack,
  handRightBack,
  handRightWing,
  handPivot,

  // Basket.
  basketPointGuard,
  basketShootingGuard,
  basketSmallForward,
  basketPowerForward,
  basketCenter,
}

/// Une case de la formation : numéro de case (clé de `slots`), poste et
/// position sur le terrain.
class LineupPosition {
  const LineupPosition({
    required this.slot,
    required this.role,
    required this.x,
    required this.y,
    this.number,
  });

  /// Clé de la case dans `LineupSlots.zones` (1..N).
  final int slot;

  /// Poste (libellés via `AppCopy.lineup`).
  final LineupPositionRole role;

  /// Abscisse normalisée (0 = gauche, 1 = droite).
  final double x;

  /// Ordonnée normalisée (0 = but adverse en haut, 1 = son propre but).
  final double y;

  /// Numéro de maillot affiché à la place du poste (rugby), sinon `null`.
  final int? number;
}

/// Formation d'un sport : ses cases, dans l'ordre des clés `1..N`.
class LineupFormation {
  const LineupFormation({
    required this.id,
    required this.sport,
    required this.positions,
  });

  /// Identifiant stable stocké dans le champ `formation` (ex. `foot11_433`).
  final String id;

  /// Sport de la formation.
  final LineupSport sport;

  /// Cases, clé `slot` de 1 à [slotCount].
  final List<LineupPosition> positions;

  /// Nombre de titulaires.
  int get slotCount => positions.length;

  /// `true` au-delà de 8 titulaires : terrain plein écran et banc en tiroir
  /// (style FUT) au lieu du banc affiché sous le terrain.
  bool get usesBenchDrawer => slotCount > lineupBenchDrawerThreshold;

  /// Case [slot], ou `null` si elle n'existe pas dans cette formation.
  LineupPosition? positionOf(int slot) {
    for (final position in positions) {
      if (position.slot == slot) return position;
    }
    return null;
  }
}

/// Au-delà de ce nombre de titulaires, le banc passe en tiroir.
const int lineupBenchDrawerThreshold = 8;

/// Sport de compo pour le sport du club, ou `null` s'il n'est pas géré
/// (sport individuel, « autre »…).
LineupSport? lineupSportFor(String? clubSport) {
  return switch (normalizeSportKey(clubSport)) {
    'volleyball' => LineupSport.volleyball,
    'football' => LineupSport.football,
    'rugby' => LineupSport.rugby,
    'handball' => LineupSport.handball,
    'basketball' => LineupSport.basketball,
    _ => null,
  };
}

/// Nombre habituel de titulaires de [sport] (11 au foot, 15 au rugby…) :
/// le nombre d'une formation n'est affiché que s'il en diffère.
int lineupStandardStarters(LineupSport sport) => switch (sport) {
  LineupSport.volleyball => 6,
  LineupSport.football => 11,
  LineupSport.rugby => 15,
  LineupSport.handball => 7,
  LineupSport.basketball => 5,
};

/// Formations proposées pour [sport] (la première est celle par défaut).
/// Vide pour le volley, qui garde son demi-terrain à zones.
List<LineupFormation> lineupFormationsFor(LineupSport sport) => switch (sport) {
  LineupSport.volleyball => const [],
  LineupSport.football => _footballFormations,
  LineupSport.rugby => _rugbyFormations,
  LineupSport.handball => _handballFormations,
  LineupSport.basketball => _basketballFormations,
};

/// Formation [formationId] de [sport], sinon la formation par défaut ;
/// `null` pour le volley.
LineupFormation? resolveLineupFormation(
  LineupSport sport,
  String? formationId,
) {
  final formations = lineupFormationsFor(sport);
  if (formations.isEmpty) return null;
  for (final formation in formations) {
    if (formation.id == formationId) return formation;
  }
  return formations.first;
}

typedef _P = LineupPosition;
typedef _R = LineupPositionRole;

// ——— Foot ———
// Cases : gardien, défense de gauche à droite, milieux, attaque. D'une
// formation à l'autre, une même case reste dans la même ligne autant que
// possible : changer de formation déplace les joueurs sans les mélanger.

const _footKeeper = _P(slot: 1, role: _R.goalkeeper, x: 0.5, y: 0.9);

const _footBackFour = [
  _footKeeper,
  _P(slot: 2, role: _R.leftBack, x: 0.12, y: 0.68),
  _P(slot: 3, role: _R.centreBack, x: 0.37, y: 0.72),
  _P(slot: 4, role: _R.centreBack, x: 0.63, y: 0.72),
  _P(slot: 5, role: _R.rightBack, x: 0.88, y: 0.68),
];

const _footBackThree = [
  _footKeeper,
  _P(slot: 2, role: _R.centreBack, x: 0.22, y: 0.71),
  _P(slot: 3, role: _R.centreBack, x: 0.5, y: 0.73),
  _P(slot: 4, role: _R.centreBack, x: 0.78, y: 0.71),
];

const _footBackFive = [
  _footKeeper,
  _P(slot: 2, role: _R.leftWingBack, x: 0.1, y: 0.62),
  _P(slot: 3, role: _R.centreBack, x: 0.3, y: 0.72),
  _P(slot: 4, role: _R.centreBack, x: 0.5, y: 0.74),
  _P(slot: 5, role: _R.centreBack, x: 0.7, y: 0.72),
  _P(slot: 6, role: _R.rightWingBack, x: 0.9, y: 0.62),
];

/// Formation de foot [id] : [positions] complétées du sport.
LineupFormation _foot(String id, List<LineupPosition> positions) =>
    LineupFormation(id: id, sport: LineupSport.football, positions: positions);

final _footballFormations = [
  // — Foot à 11, défense à 4 —
  _foot('foot11_433', const [
    ..._footBackFour,
    _P(slot: 6, role: _R.centralMidfielder, x: 0.2, y: 0.46),
    _P(slot: 7, role: _R.centralMidfielder, x: 0.5, y: 0.5),
    _P(slot: 8, role: _R.centralMidfielder, x: 0.8, y: 0.46),
    _P(slot: 9, role: _R.leftWinger, x: 0.17, y: 0.2),
    _P(slot: 10, role: _R.striker, x: 0.5, y: 0.14),
    _P(slot: 11, role: _R.rightWinger, x: 0.83, y: 0.2),
  ]),
  _foot('foot11_433_def', const [
    ..._footBackFour,
    _P(slot: 6, role: _R.centralMidfielder, x: 0.22, y: 0.42),
    _P(slot: 7, role: _R.defensiveMidfielder, x: 0.5, y: 0.55),
    _P(slot: 8, role: _R.centralMidfielder, x: 0.78, y: 0.42),
    _P(slot: 9, role: _R.leftWinger, x: 0.17, y: 0.2),
    _P(slot: 10, role: _R.striker, x: 0.5, y: 0.14),
    _P(slot: 11, role: _R.rightWinger, x: 0.83, y: 0.2),
  ]),
  _foot('foot11_433_off', const [
    ..._footBackFour,
    _P(slot: 6, role: _R.centralMidfielder, x: 0.25, y: 0.52),
    _P(slot: 7, role: _R.attackingMidfielder, x: 0.5, y: 0.38),
    _P(slot: 8, role: _R.centralMidfielder, x: 0.75, y: 0.52),
    _P(slot: 9, role: _R.leftWinger, x: 0.15, y: 0.21),
    _P(slot: 10, role: _R.striker, x: 0.5, y: 0.13),
    _P(slot: 11, role: _R.rightWinger, x: 0.85, y: 0.21),
  ]),
  _foot('foot11_442', const [
    ..._footBackFour,
    _P(slot: 6, role: _R.leftMidfielder, x: 0.12, y: 0.44),
    _P(slot: 7, role: _R.centralMidfielder, x: 0.37, y: 0.48),
    _P(slot: 8, role: _R.centralMidfielder, x: 0.63, y: 0.48),
    _P(slot: 9, role: _R.rightMidfielder, x: 0.88, y: 0.44),
    _P(slot: 10, role: _R.striker, x: 0.33, y: 0.17),
    _P(slot: 11, role: _R.striker, x: 0.67, y: 0.17),
  ]),
  _foot('foot11_442_diamond', const [
    ..._footBackFour,
    _P(slot: 6, role: _R.centralMidfielder, x: 0.2, y: 0.45),
    _P(slot: 7, role: _R.defensiveMidfielder, x: 0.5, y: 0.56),
    _P(slot: 8, role: _R.centralMidfielder, x: 0.8, y: 0.45),
    _P(slot: 9, role: _R.attackingMidfielder, x: 0.5, y: 0.34),
    _P(slot: 10, role: _R.striker, x: 0.33, y: 0.15),
    _P(slot: 11, role: _R.striker, x: 0.67, y: 0.15),
  ]),
  _foot('foot11_4411', const [
    ..._footBackFour,
    _P(slot: 6, role: _R.leftMidfielder, x: 0.12, y: 0.46),
    _P(slot: 7, role: _R.centralMidfielder, x: 0.37, y: 0.5),
    _P(slot: 8, role: _R.centralMidfielder, x: 0.63, y: 0.5),
    _P(slot: 9, role: _R.rightMidfielder, x: 0.88, y: 0.46),
    _P(slot: 10, role: _R.attackingMidfielder, x: 0.5, y: 0.31),
    _P(slot: 11, role: _R.striker, x: 0.5, y: 0.13),
  ]),
  _foot('foot11_4141', const [
    ..._footBackFour,
    _P(slot: 6, role: _R.leftMidfielder, x: 0.12, y: 0.37),
    _P(slot: 7, role: _R.defensiveMidfielder, x: 0.5, y: 0.56),
    _P(slot: 8, role: _R.centralMidfielder, x: 0.37, y: 0.41),
    _P(slot: 9, role: _R.centralMidfielder, x: 0.63, y: 0.41),
    _P(slot: 10, role: _R.rightMidfielder, x: 0.88, y: 0.37),
    _P(slot: 11, role: _R.striker, x: 0.5, y: 0.14),
  ]),
  _foot('foot11_451', const [
    ..._footBackFour,
    _P(slot: 6, role: _R.leftMidfielder, x: 0.1, y: 0.4),
    _P(slot: 7, role: _R.centralMidfielder, x: 0.3, y: 0.48),
    _P(slot: 8, role: _R.centralMidfielder, x: 0.5, y: 0.54),
    _P(slot: 9, role: _R.centralMidfielder, x: 0.7, y: 0.48),
    _P(slot: 10, role: _R.rightMidfielder, x: 0.9, y: 0.4),
    _P(slot: 11, role: _R.striker, x: 0.5, y: 0.15),
  ]),
  _foot('foot11_4231', const [
    ..._footBackFour,
    _P(slot: 6, role: _R.defensiveMidfielder, x: 0.33, y: 0.54),
    _P(slot: 7, role: _R.defensiveMidfielder, x: 0.67, y: 0.54),
    _P(slot: 8, role: _R.leftAttackingMidfielder, x: 0.14, y: 0.33),
    _P(slot: 9, role: _R.attackingMidfielder, x: 0.5, y: 0.35),
    _P(slot: 10, role: _R.rightAttackingMidfielder, x: 0.86, y: 0.33),
    _P(slot: 11, role: _R.striker, x: 0.5, y: 0.13),
  ]),
  _foot('foot11_4321', const [
    ..._footBackFour,
    _P(slot: 6, role: _R.centralMidfielder, x: 0.2, y: 0.5),
    _P(slot: 7, role: _R.centralMidfielder, x: 0.5, y: 0.53),
    _P(slot: 8, role: _R.centralMidfielder, x: 0.8, y: 0.5),
    _P(slot: 9, role: _R.leftAttackingMidfielder, x: 0.3, y: 0.32),
    _P(slot: 10, role: _R.rightAttackingMidfielder, x: 0.7, y: 0.32),
    _P(slot: 11, role: _R.striker, x: 0.5, y: 0.13),
  ]),
  _foot('foot11_4312', const [
    ..._footBackFour,
    _P(slot: 6, role: _R.centralMidfielder, x: 0.2, y: 0.5),
    _P(slot: 7, role: _R.centralMidfielder, x: 0.5, y: 0.54),
    _P(slot: 8, role: _R.centralMidfielder, x: 0.8, y: 0.5),
    _P(slot: 9, role: _R.attackingMidfielder, x: 0.5, y: 0.34),
    _P(slot: 10, role: _R.striker, x: 0.33, y: 0.15),
    _P(slot: 11, role: _R.striker, x: 0.67, y: 0.15),
  ]),
  _foot('foot11_4222', const [
    ..._footBackFour,
    _P(slot: 6, role: _R.defensiveMidfielder, x: 0.33, y: 0.54),
    _P(slot: 7, role: _R.defensiveMidfielder, x: 0.67, y: 0.54),
    _P(slot: 8, role: _R.leftAttackingMidfielder, x: 0.15, y: 0.34),
    _P(slot: 9, role: _R.rightAttackingMidfielder, x: 0.85, y: 0.34),
    _P(slot: 10, role: _R.striker, x: 0.33, y: 0.15),
    _P(slot: 11, role: _R.striker, x: 0.67, y: 0.15),
  ]),
  _foot('foot11_424', const [
    ..._footBackFour,
    _P(slot: 6, role: _R.centralMidfielder, x: 0.33, y: 0.48),
    _P(slot: 7, role: _R.centralMidfielder, x: 0.67, y: 0.48),
    _P(slot: 8, role: _R.leftWinger, x: 0.12, y: 0.24),
    _P(slot: 9, role: _R.striker, x: 0.37, y: 0.15),
    _P(slot: 10, role: _R.striker, x: 0.63, y: 0.15),
    _P(slot: 11, role: _R.rightWinger, x: 0.88, y: 0.24),
  ]),
  // — Foot à 11, défense à 3 —
  _foot('foot11_343', const [
    ..._footBackThree,
    _P(slot: 5, role: _R.leftMidfielder, x: 0.1, y: 0.46),
    _P(slot: 6, role: _R.centralMidfielder, x: 0.37, y: 0.5),
    _P(slot: 7, role: _R.centralMidfielder, x: 0.63, y: 0.5),
    _P(slot: 8, role: _R.rightMidfielder, x: 0.9, y: 0.46),
    _P(slot: 9, role: _R.leftWinger, x: 0.17, y: 0.2),
    _P(slot: 10, role: _R.striker, x: 0.5, y: 0.14),
    _P(slot: 11, role: _R.rightWinger, x: 0.83, y: 0.2),
  ]),
  _foot('foot11_3412', const [
    ..._footBackThree,
    _P(slot: 5, role: _R.leftMidfielder, x: 0.1, y: 0.47),
    _P(slot: 6, role: _R.centralMidfielder, x: 0.37, y: 0.52),
    _P(slot: 7, role: _R.centralMidfielder, x: 0.63, y: 0.52),
    _P(slot: 8, role: _R.rightMidfielder, x: 0.9, y: 0.47),
    _P(slot: 9, role: _R.attackingMidfielder, x: 0.5, y: 0.33),
    _P(slot: 10, role: _R.striker, x: 0.33, y: 0.15),
    _P(slot: 11, role: _R.striker, x: 0.67, y: 0.15),
  ]),
  _foot('foot11_3421', const [
    ..._footBackThree,
    _P(slot: 5, role: _R.leftMidfielder, x: 0.1, y: 0.47),
    _P(slot: 6, role: _R.centralMidfielder, x: 0.37, y: 0.52),
    _P(slot: 7, role: _R.centralMidfielder, x: 0.63, y: 0.52),
    _P(slot: 8, role: _R.rightMidfielder, x: 0.9, y: 0.47),
    _P(slot: 9, role: _R.leftAttackingMidfielder, x: 0.3, y: 0.31),
    _P(slot: 10, role: _R.rightAttackingMidfielder, x: 0.7, y: 0.31),
    _P(slot: 11, role: _R.striker, x: 0.5, y: 0.13),
  ]),
  _foot('foot11_352', const [
    ..._footBackThree,
    _P(slot: 5, role: _R.leftMidfielder, x: 0.1, y: 0.42),
    _P(slot: 6, role: _R.defensiveMidfielder, x: 0.33, y: 0.53),
    _P(slot: 7, role: _R.defensiveMidfielder, x: 0.67, y: 0.53),
    _P(slot: 8, role: _R.rightMidfielder, x: 0.9, y: 0.42),
    _P(slot: 9, role: _R.attackingMidfielder, x: 0.5, y: 0.34),
    _P(slot: 10, role: _R.striker, x: 0.33, y: 0.15),
    _P(slot: 11, role: _R.striker, x: 0.67, y: 0.15),
  ]),
  // — Foot à 11, défense à 5 —
  _foot('foot11_532', const [
    ..._footBackFive,
    _P(slot: 7, role: _R.centralMidfielder, x: 0.2, y: 0.44),
    _P(slot: 8, role: _R.centralMidfielder, x: 0.5, y: 0.48),
    _P(slot: 9, role: _R.centralMidfielder, x: 0.8, y: 0.44),
    _P(slot: 10, role: _R.striker, x: 0.33, y: 0.16),
    _P(slot: 11, role: _R.striker, x: 0.67, y: 0.16),
  ]),
  _foot('foot11_541', const [
    ..._footBackFive,
    _P(slot: 7, role: _R.leftMidfielder, x: 0.12, y: 0.42),
    _P(slot: 8, role: _R.centralMidfielder, x: 0.37, y: 0.47),
    _P(slot: 9, role: _R.centralMidfielder, x: 0.63, y: 0.47),
    _P(slot: 10, role: _R.rightMidfielder, x: 0.88, y: 0.42),
    _P(slot: 11, role: _R.striker, x: 0.5, y: 0.16),
  ]),
  _foot('foot11_523', const [
    ..._footBackFive,
    _P(slot: 7, role: _R.centralMidfielder, x: 0.33, y: 0.48),
    _P(slot: 8, role: _R.centralMidfielder, x: 0.67, y: 0.48),
    _P(slot: 9, role: _R.leftWinger, x: 0.17, y: 0.21),
    _P(slot: 10, role: _R.striker, x: 0.5, y: 0.14),
    _P(slot: 11, role: _R.rightWinger, x: 0.83, y: 0.21),
  ]),
  // — Foot à 8 —
  _foot('foot8_331', const [
    _P(slot: 1, role: _R.goalkeeper, x: 0.5, y: 0.88),
    _P(slot: 2, role: _R.leftBack, x: 0.18, y: 0.66),
    _P(slot: 3, role: _R.centreBack, x: 0.5, y: 0.7),
    _P(slot: 4, role: _R.rightBack, x: 0.82, y: 0.66),
    _P(slot: 5, role: _R.leftMidfielder, x: 0.18, y: 0.42),
    _P(slot: 6, role: _R.centralMidfielder, x: 0.5, y: 0.45),
    _P(slot: 7, role: _R.rightMidfielder, x: 0.82, y: 0.42),
    _P(slot: 8, role: _R.striker, x: 0.5, y: 0.17),
  ]),
  _foot('foot8_322', const [
    _P(slot: 1, role: _R.goalkeeper, x: 0.5, y: 0.88),
    _P(slot: 2, role: _R.leftBack, x: 0.18, y: 0.66),
    _P(slot: 3, role: _R.centreBack, x: 0.5, y: 0.7),
    _P(slot: 4, role: _R.rightBack, x: 0.82, y: 0.66),
    _P(slot: 5, role: _R.centralMidfielder, x: 0.33, y: 0.45),
    _P(slot: 6, role: _R.centralMidfielder, x: 0.67, y: 0.45),
    _P(slot: 7, role: _R.striker, x: 0.33, y: 0.18),
    _P(slot: 8, role: _R.striker, x: 0.67, y: 0.18),
  ]),
  _foot('foot8_232', const [
    _P(slot: 1, role: _R.goalkeeper, x: 0.5, y: 0.88),
    _P(slot: 2, role: _R.centreBack, x: 0.3, y: 0.68),
    _P(slot: 3, role: _R.centreBack, x: 0.7, y: 0.68),
    _P(slot: 4, role: _R.leftMidfielder, x: 0.15, y: 0.44),
    _P(slot: 5, role: _R.centralMidfielder, x: 0.5, y: 0.47),
    _P(slot: 6, role: _R.rightMidfielder, x: 0.85, y: 0.44),
    _P(slot: 7, role: _R.striker, x: 0.33, y: 0.18),
    _P(slot: 8, role: _R.striker, x: 0.67, y: 0.18),
  ]),
  _foot('foot8_3121', const [
    _P(slot: 1, role: _R.goalkeeper, x: 0.5, y: 0.88),
    _P(slot: 2, role: _R.leftBack, x: 0.18, y: 0.68),
    _P(slot: 3, role: _R.centreBack, x: 0.5, y: 0.72),
    _P(slot: 4, role: _R.rightBack, x: 0.82, y: 0.68),
    _P(slot: 5, role: _R.defensiveMidfielder, x: 0.5, y: 0.52),
    _P(slot: 6, role: _R.leftAttackingMidfielder, x: 0.2, y: 0.36),
    _P(slot: 7, role: _R.rightAttackingMidfielder, x: 0.8, y: 0.36),
    _P(slot: 8, role: _R.striker, x: 0.5, y: 0.16),
  ]),
  // — Foot à 5 —
  _foot('foot5_121', const [
    _P(slot: 1, role: _R.goalkeeper, x: 0.5, y: 0.86),
    _P(slot: 2, role: _R.centreBack, x: 0.5, y: 0.64),
    _P(slot: 3, role: _R.leftMidfielder, x: 0.2, y: 0.42),
    _P(slot: 4, role: _R.rightMidfielder, x: 0.8, y: 0.42),
    _P(slot: 5, role: _R.striker, x: 0.5, y: 0.18),
  ]),
  _foot('foot5_22', const [
    _P(slot: 1, role: _R.goalkeeper, x: 0.5, y: 0.86),
    _P(slot: 2, role: _R.centreBack, x: 0.3, y: 0.62),
    _P(slot: 3, role: _R.centreBack, x: 0.7, y: 0.62),
    _P(slot: 4, role: _R.striker, x: 0.3, y: 0.24),
    _P(slot: 5, role: _R.striker, x: 0.7, y: 0.24),
  ]),
  _foot('foot5_211', const [
    _P(slot: 1, role: _R.goalkeeper, x: 0.5, y: 0.86),
    _P(slot: 2, role: _R.centreBack, x: 0.3, y: 0.64),
    _P(slot: 3, role: _R.centreBack, x: 0.7, y: 0.64),
    _P(slot: 4, role: _R.centralMidfielder, x: 0.5, y: 0.43),
    _P(slot: 5, role: _R.striker, x: 0.5, y: 0.18),
  ]),
  _foot('foot5_112', const [
    _P(slot: 1, role: _R.goalkeeper, x: 0.5, y: 0.86),
    _P(slot: 2, role: _R.centreBack, x: 0.5, y: 0.66),
    _P(slot: 3, role: _R.centralMidfielder, x: 0.5, y: 0.45),
    _P(slot: 4, role: _R.striker, x: 0.3, y: 0.19),
    _P(slot: 5, role: _R.striker, x: 0.7, y: 0.19),
  ]),
];

// ——— Rugby ———
// Le pack en haut (au contact), l'arrière en bas, comme une feuille de match.

const _rugbyFormations = [
  LineupFormation(
    id: 'rugby15',
    sport: LineupSport.rugby,
    positions: [
      _P(slot: 1, number: 1, role: _R.rugbyLooseheadProp, x: 0.3, y: 0.09),
      _P(slot: 2, number: 2, role: _R.rugbyHooker, x: 0.5, y: 0.09),
      _P(slot: 3, number: 3, role: _R.rugbyTightheadProp, x: 0.7, y: 0.09),
      _P(slot: 4, number: 4, role: _R.rugbyLock, x: 0.39, y: 0.23),
      _P(slot: 5, number: 5, role: _R.rugbyLock, x: 0.61, y: 0.23),
      _P(slot: 6, number: 6, role: _R.rugbyBlindsideFlanker, x: 0.15, y: 0.26),
      _P(slot: 7, number: 7, role: _R.rugbyOpensideFlanker, x: 0.85, y: 0.26),
      _P(slot: 8, number: 8, role: _R.rugbyNumberEight, x: 0.5, y: 0.37),
      _P(slot: 9, number: 9, role: _R.rugbyScrumHalf, x: 0.33, y: 0.5),
      _P(slot: 10, number: 10, role: _R.rugbyFlyHalf, x: 0.67, y: 0.52),
      _P(slot: 11, number: 11, role: _R.rugbyLeftWing, x: 0.1, y: 0.68),
      _P(slot: 12, number: 12, role: _R.rugbyInsideCentre, x: 0.37, y: 0.66),
      _P(slot: 13, number: 13, role: _R.rugbyOutsideCentre, x: 0.63, y: 0.66),
      _P(slot: 14, number: 14, role: _R.rugbyRightWing, x: 0.9, y: 0.68),
      _P(slot: 15, number: 15, role: _R.rugbyFullback, x: 0.5, y: 0.86),
    ],
  ),
  LineupFormation(
    id: 'rugby7',
    sport: LineupSport.rugby,
    positions: [
      _P(slot: 1, number: 1, role: _R.rugbyLooseheadProp, x: 0.28, y: 0.15),
      _P(slot: 2, number: 2, role: _R.rugbyHooker, x: 0.5, y: 0.15),
      _P(slot: 3, number: 3, role: _R.rugbyTightheadProp, x: 0.72, y: 0.15),
      _P(slot: 4, number: 4, role: _R.rugbyScrumHalf, x: 0.4, y: 0.4),
      _P(slot: 5, number: 5, role: _R.rugbyFlyHalf, x: 0.62, y: 0.52),
      _P(slot: 6, number: 6, role: _R.rugbyInsideCentre, x: 0.3, y: 0.66),
      _P(slot: 7, number: 7, role: _R.rugbyRightWing, x: 0.8, y: 0.74),
    ],
  ),
];

// ——— Hand ———

const _handballFormations = [
  LineupFormation(
    id: 'hand7',
    sport: LineupSport.handball,
    positions: [
      _P(slot: 1, role: _R.handGoalkeeper, x: 0.5, y: 0.88),
      _P(slot: 2, role: _R.handLeftWing, x: 0.1, y: 0.22),
      _P(slot: 3, role: _R.handLeftBack, x: 0.26, y: 0.5),
      _P(slot: 4, role: _R.handCentreBack, x: 0.5, y: 0.58),
      _P(slot: 5, role: _R.handRightBack, x: 0.74, y: 0.5),
      _P(slot: 6, role: _R.handRightWing, x: 0.9, y: 0.22),
      _P(slot: 7, role: _R.handPivot, x: 0.5, y: 0.24),
    ],
  ),
  LineupFormation(
    id: 'hand7_2piv',
    sport: LineupSport.handball,
    positions: [
      _P(slot: 1, role: _R.handGoalkeeper, x: 0.5, y: 0.88),
      _P(slot: 2, role: _R.handLeftWing, x: 0.1, y: 0.22),
      _P(slot: 3, role: _R.handLeftBack, x: 0.3, y: 0.52),
      _P(slot: 4, role: _R.handPivot, x: 0.37, y: 0.24),
      _P(slot: 5, role: _R.handRightBack, x: 0.7, y: 0.52),
      _P(slot: 6, role: _R.handRightWing, x: 0.9, y: 0.22),
      _P(slot: 7, role: _R.handPivot, x: 0.63, y: 0.24),
    ],
  ),
];

// ——— Basket ———

const _basketballFormations = [
  LineupFormation(
    id: 'basket5',
    sport: LineupSport.basketball,
    positions: [
      _P(slot: 1, role: _R.basketPointGuard, x: 0.5, y: 0.78),
      _P(slot: 2, role: _R.basketShootingGuard, x: 0.83, y: 0.56),
      _P(slot: 3, role: _R.basketSmallForward, x: 0.17, y: 0.5),
      _P(slot: 4, role: _R.basketPowerForward, x: 0.68, y: 0.27),
      _P(slot: 5, role: _R.basketCenter, x: 0.34, y: 0.22),
    ],
  ),
  LineupFormation(
    id: 'basket5_41',
    sport: LineupSport.basketball,
    positions: [
      _P(slot: 1, role: _R.basketPointGuard, x: 0.32, y: 0.74),
      _P(slot: 2, role: _R.basketShootingGuard, x: 0.68, y: 0.74),
      _P(slot: 3, role: _R.basketSmallForward, x: 0.12, y: 0.3),
      _P(slot: 4, role: _R.basketPowerForward, x: 0.88, y: 0.3),
      _P(slot: 5, role: _R.basketCenter, x: 0.5, y: 0.22),
    ],
  ),
];
