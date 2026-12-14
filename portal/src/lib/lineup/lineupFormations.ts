/** Sports collectifs dont le portail sait dessiner la compo de match. */
export type LineupSport = "volleyball" | "football" | "rugby" | "handball" | "basketball";

/** Poste d'une case de formation (mêmes valeurs que l'enum Dart `LineupPositionRole`). */
export type LineupPositionRole =
  | "goalkeeper"
  | "leftBack"
  | "centreBack"
  | "rightBack"
  | "leftWingBack"
  | "rightWingBack"
  | "defensiveMidfielder"
  | "leftMidfielder"
  | "centralMidfielder"
  | "rightMidfielder"
  | "attackingMidfielder"
  | "leftAttackingMidfielder"
  | "rightAttackingMidfielder"
  | "leftWinger"
  | "rightWinger"
  | "striker"
  | "rugbyLooseheadProp"
  | "rugbyHooker"
  | "rugbyTightheadProp"
  | "rugbyLock"
  | "rugbyBlindsideFlanker"
  | "rugbyOpensideFlanker"
  | "rugbyNumberEight"
  | "rugbyScrumHalf"
  | "rugbyFlyHalf"
  | "rugbyLeftWing"
  | "rugbyInsideCentre"
  | "rugbyOutsideCentre"
  | "rugbyRightWing"
  | "rugbyFullback"
  | "handGoalkeeper"
  | "handLeftWing"
  | "handLeftBack"
  | "handCentreBack"
  | "handRightBack"
  | "handRightWing"
  | "handPivot"
  | "basketPointGuard"
  | "basketShootingGuard"
  | "basketSmallForward"
  | "basketPowerForward"
  | "basketCenter";

/** Case d'une formation : numéro de case, poste et position normalisée sur le terrain. */
export type LineupPosition = {
  slot: number;
  role: LineupPositionRole;
  /** Abscisse normalisée (0 = gauche, 1 = droite). */
  x: number;
  /** Ordonnée normalisée (0 = but adverse en haut, 1 = son propre but). */
  y: number;
  /** Numéro de maillot affiché à la place du poste (rugby), sinon `null`. */
  number: number | null;
};

/** Formation d'un sport : ses cases dans l'ordre des clés 1..N. */
export type LineupFormation = {
  id: string;
  sport: LineupSport;
  positions: LineupPosition[];
};

const LINEUP_SPORTS: readonly string[] = ["volleyball", "football", "rugby", "handball", "basketball"];

/**
 * Sport de compo pour le sport du club, ou `null` s'il n'est pas géré
 * (normalisation comme `sportEmoji` : minuscules, sans accents ni tirets).
 */
export function lineupSportFor(clubSport: string | null | undefined): LineupSport | null {
  const key = (clubSport ?? "")
    .toLowerCase()
    .trim()
    .normalize("NFD")
    .replace(/\p{M}/gu, "")
    .replace(/-/g, "");
  return LINEUP_SPORTS.includes(key) ? (key as LineupSport) : null;
}

/** Nombre habituel de titulaires du sport (le nombre d'une formation n'est rappelé que s'il en diffère). */
export function lineupStandardStarters(sport: LineupSport): number {
  switch (sport) {
    case "volleyball":
      return 6;
    case "football":
      return 11;
    case "rugby":
      return 15;
    case "handball":
      return 7;
    case "basketball":
      return 5;
  }
}

/** Raccourci de déclaration d'une case. */
function p(slot: number, role: LineupPositionRole, x: number, y: number, number: number | null = null): LineupPosition {
  return { slot, role, x, y, number };
}

const FOOTBALL_FORMATIONS: LineupFormation[] = [
  {
    id: "foot11_433",
    sport: "football",
    positions: [
      p(1, "goalkeeper", 0.5, 0.9),
      p(2, "leftBack", 0.12, 0.68),
      p(3, "centreBack", 0.37, 0.72),
      p(4, "centreBack", 0.63, 0.72),
      p(5, "rightBack", 0.88, 0.68),
      p(6, "centralMidfielder", 0.2, 0.46),
      p(7, "centralMidfielder", 0.5, 0.5),
      p(8, "centralMidfielder", 0.8, 0.46),
      p(9, "leftWinger", 0.17, 0.2),
      p(10, "striker", 0.5, 0.14),
      p(11, "rightWinger", 0.83, 0.2),
    ],
  },
  {
    id: "foot11_433_def",
    sport: "football",
    positions: [
      p(1, "goalkeeper", 0.5, 0.9),
      p(2, "leftBack", 0.12, 0.68),
      p(3, "centreBack", 0.37, 0.72),
      p(4, "centreBack", 0.63, 0.72),
      p(5, "rightBack", 0.88, 0.68),
      p(6, "centralMidfielder", 0.22, 0.42),
      p(7, "defensiveMidfielder", 0.5, 0.55),
      p(8, "centralMidfielder", 0.78, 0.42),
      p(9, "leftWinger", 0.17, 0.2),
      p(10, "striker", 0.5, 0.14),
      p(11, "rightWinger", 0.83, 0.2),
    ],
  },
  {
    id: "foot11_433_off",
    sport: "football",
    positions: [
      p(1, "goalkeeper", 0.5, 0.9),
      p(2, "leftBack", 0.12, 0.68),
      p(3, "centreBack", 0.37, 0.72),
      p(4, "centreBack", 0.63, 0.72),
      p(5, "rightBack", 0.88, 0.68),
      p(6, "centralMidfielder", 0.25, 0.52),
      p(7, "attackingMidfielder", 0.5, 0.38),
      p(8, "centralMidfielder", 0.75, 0.52),
      p(9, "leftWinger", 0.15, 0.21),
      p(10, "striker", 0.5, 0.13),
      p(11, "rightWinger", 0.85, 0.21),
    ],
  },
  {
    id: "foot11_442",
    sport: "football",
    positions: [
      p(1, "goalkeeper", 0.5, 0.9),
      p(2, "leftBack", 0.12, 0.68),
      p(3, "centreBack", 0.37, 0.72),
      p(4, "centreBack", 0.63, 0.72),
      p(5, "rightBack", 0.88, 0.68),
      p(6, "leftMidfielder", 0.12, 0.44),
      p(7, "centralMidfielder", 0.37, 0.48),
      p(8, "centralMidfielder", 0.63, 0.48),
      p(9, "rightMidfielder", 0.88, 0.44),
      p(10, "striker", 0.33, 0.17),
      p(11, "striker", 0.67, 0.17),
    ],
  },
  {
    id: "foot11_442_diamond",
    sport: "football",
    positions: [
      p(1, "goalkeeper", 0.5, 0.9),
      p(2, "leftBack", 0.12, 0.68),
      p(3, "centreBack", 0.37, 0.72),
      p(4, "centreBack", 0.63, 0.72),
      p(5, "rightBack", 0.88, 0.68),
      p(6, "centralMidfielder", 0.2, 0.45),
      p(7, "defensiveMidfielder", 0.5, 0.56),
      p(8, "centralMidfielder", 0.8, 0.45),
      p(9, "attackingMidfielder", 0.5, 0.34),
      p(10, "striker", 0.33, 0.15),
      p(11, "striker", 0.67, 0.15),
    ],
  },
  {
    id: "foot11_4411",
    sport: "football",
    positions: [
      p(1, "goalkeeper", 0.5, 0.9),
      p(2, "leftBack", 0.12, 0.68),
      p(3, "centreBack", 0.37, 0.72),
      p(4, "centreBack", 0.63, 0.72),
      p(5, "rightBack", 0.88, 0.68),
      p(6, "leftMidfielder", 0.12, 0.46),
      p(7, "centralMidfielder", 0.37, 0.5),
      p(8, "centralMidfielder", 0.63, 0.5),
      p(9, "rightMidfielder", 0.88, 0.46),
      p(10, "attackingMidfielder", 0.5, 0.31),
      p(11, "striker", 0.5, 0.13),
    ],
  },
  {
    id: "foot11_4141",
    sport: "football",
    positions: [
      p(1, "goalkeeper", 0.5, 0.9),
      p(2, "leftBack", 0.12, 0.68),
      p(3, "centreBack", 0.37, 0.72),
      p(4, "centreBack", 0.63, 0.72),
      p(5, "rightBack", 0.88, 0.68),
      p(6, "leftMidfielder", 0.12, 0.37),
      p(7, "defensiveMidfielder", 0.5, 0.56),
      p(8, "centralMidfielder", 0.37, 0.41),
      p(9, "centralMidfielder", 0.63, 0.41),
      p(10, "rightMidfielder", 0.88, 0.37),
      p(11, "striker", 0.5, 0.14),
    ],
  },
  {
    id: "foot11_451",
    sport: "football",
    positions: [
      p(1, "goalkeeper", 0.5, 0.9),
      p(2, "leftBack", 0.12, 0.68),
      p(3, "centreBack", 0.37, 0.72),
      p(4, "centreBack", 0.63, 0.72),
      p(5, "rightBack", 0.88, 0.68),
      p(6, "leftMidfielder", 0.1, 0.4),
      p(7, "centralMidfielder", 0.3, 0.48),
      p(8, "centralMidfielder", 0.5, 0.54),
      p(9, "centralMidfielder", 0.7, 0.48),
      p(10, "rightMidfielder", 0.9, 0.4),
      p(11, "striker", 0.5, 0.15),
    ],
  },
  {
    id: "foot11_4231",
    sport: "football",
    positions: [
      p(1, "goalkeeper", 0.5, 0.9),
      p(2, "leftBack", 0.12, 0.68),
      p(3, "centreBack", 0.37, 0.72),
      p(4, "centreBack", 0.63, 0.72),
      p(5, "rightBack", 0.88, 0.68),
      p(6, "defensiveMidfielder", 0.33, 0.54),
      p(7, "defensiveMidfielder", 0.67, 0.54),
      p(8, "leftAttackingMidfielder", 0.14, 0.33),
      p(9, "attackingMidfielder", 0.5, 0.35),
      p(10, "rightAttackingMidfielder", 0.86, 0.33),
      p(11, "striker", 0.5, 0.13),
    ],
  },
  {
    id: "foot11_4321",
    sport: "football",
    positions: [
      p(1, "goalkeeper", 0.5, 0.9),
      p(2, "leftBack", 0.12, 0.68),
      p(3, "centreBack", 0.37, 0.72),
      p(4, "centreBack", 0.63, 0.72),
      p(5, "rightBack", 0.88, 0.68),
      p(6, "centralMidfielder", 0.2, 0.5),
      p(7, "centralMidfielder", 0.5, 0.53),
      p(8, "centralMidfielder", 0.8, 0.5),
      p(9, "leftAttackingMidfielder", 0.3, 0.32),
      p(10, "rightAttackingMidfielder", 0.7, 0.32),
      p(11, "striker", 0.5, 0.13),
    ],
  },
  {
    id: "foot11_4312",
    sport: "football",
    positions: [
      p(1, "goalkeeper", 0.5, 0.9),
      p(2, "leftBack", 0.12, 0.68),
      p(3, "centreBack", 0.37, 0.72),
      p(4, "centreBack", 0.63, 0.72),
      p(5, "rightBack", 0.88, 0.68),
      p(6, "centralMidfielder", 0.2, 0.5),
      p(7, "centralMidfielder", 0.5, 0.54),
      p(8, "centralMidfielder", 0.8, 0.5),
      p(9, "attackingMidfielder", 0.5, 0.34),
      p(10, "striker", 0.33, 0.15),
      p(11, "striker", 0.67, 0.15),
    ],
  },
  {
    id: "foot11_4222",
    sport: "football",
    positions: [
      p(1, "goalkeeper", 0.5, 0.9),
      p(2, "leftBack", 0.12, 0.68),
      p(3, "centreBack", 0.37, 0.72),
      p(4, "centreBack", 0.63, 0.72),
      p(5, "rightBack", 0.88, 0.68),
      p(6, "defensiveMidfielder", 0.33, 0.54),
      p(7, "defensiveMidfielder", 0.67, 0.54),
      p(8, "leftAttackingMidfielder", 0.15, 0.34),
      p(9, "rightAttackingMidfielder", 0.85, 0.34),
      p(10, "striker", 0.33, 0.15),
      p(11, "striker", 0.67, 0.15),
    ],
  },
  {
    id: "foot11_424",
    sport: "football",
    positions: [
      p(1, "goalkeeper", 0.5, 0.9),
      p(2, "leftBack", 0.12, 0.68),
      p(3, "centreBack", 0.37, 0.72),
      p(4, "centreBack", 0.63, 0.72),
      p(5, "rightBack", 0.88, 0.68),
      p(6, "centralMidfielder", 0.33, 0.48),
      p(7, "centralMidfielder", 0.67, 0.48),
      p(8, "leftWinger", 0.12, 0.24),
      p(9, "striker", 0.37, 0.15),
      p(10, "striker", 0.63, 0.15),
      p(11, "rightWinger", 0.88, 0.24),
    ],
  },
  {
    id: "foot11_343",
    sport: "football",
    positions: [
      p(1, "goalkeeper", 0.5, 0.9),
      p(2, "centreBack", 0.22, 0.71),
      p(3, "centreBack", 0.5, 0.73),
      p(4, "centreBack", 0.78, 0.71),
      p(5, "leftMidfielder", 0.1, 0.46),
      p(6, "centralMidfielder", 0.37, 0.5),
      p(7, "centralMidfielder", 0.63, 0.5),
      p(8, "rightMidfielder", 0.9, 0.46),
      p(9, "leftWinger", 0.17, 0.2),
      p(10, "striker", 0.5, 0.14),
      p(11, "rightWinger", 0.83, 0.2),
    ],
  },
  {
    id: "foot11_3412",
    sport: "football",
    positions: [
      p(1, "goalkeeper", 0.5, 0.9),
      p(2, "centreBack", 0.22, 0.71),
      p(3, "centreBack", 0.5, 0.73),
      p(4, "centreBack", 0.78, 0.71),
      p(5, "leftMidfielder", 0.1, 0.47),
      p(6, "centralMidfielder", 0.37, 0.52),
      p(7, "centralMidfielder", 0.63, 0.52),
      p(8, "rightMidfielder", 0.9, 0.47),
      p(9, "attackingMidfielder", 0.5, 0.33),
      p(10, "striker", 0.33, 0.15),
      p(11, "striker", 0.67, 0.15),
    ],
  },
  {
    id: "foot11_3421",
    sport: "football",
    positions: [
      p(1, "goalkeeper", 0.5, 0.9),
      p(2, "centreBack", 0.22, 0.71),
      p(3, "centreBack", 0.5, 0.73),
      p(4, "centreBack", 0.78, 0.71),
      p(5, "leftMidfielder", 0.1, 0.47),
      p(6, "centralMidfielder", 0.37, 0.52),
      p(7, "centralMidfielder", 0.63, 0.52),
      p(8, "rightMidfielder", 0.9, 0.47),
      p(9, "leftAttackingMidfielder", 0.3, 0.31),
      p(10, "rightAttackingMidfielder", 0.7, 0.31),
      p(11, "striker", 0.5, 0.13),
    ],
  },
  {
    id: "foot11_352",
    sport: "football",
    positions: [
      p(1, "goalkeeper", 0.5, 0.9),
      p(2, "centreBack", 0.22, 0.71),
      p(3, "centreBack", 0.5, 0.73),
      p(4, "centreBack", 0.78, 0.71),
      p(5, "leftMidfielder", 0.1, 0.42),
      p(6, "defensiveMidfielder", 0.33, 0.53),
      p(7, "defensiveMidfielder", 0.67, 0.53),
      p(8, "rightMidfielder", 0.9, 0.42),
      p(9, "attackingMidfielder", 0.5, 0.34),
      p(10, "striker", 0.33, 0.15),
      p(11, "striker", 0.67, 0.15),
    ],
  },
  {
    id: "foot11_532",
    sport: "football",
    positions: [
      p(1, "goalkeeper", 0.5, 0.9),
      p(2, "leftWingBack", 0.1, 0.62),
      p(3, "centreBack", 0.3, 0.72),
      p(4, "centreBack", 0.5, 0.74),
      p(5, "centreBack", 0.7, 0.72),
      p(6, "rightWingBack", 0.9, 0.62),
      p(7, "centralMidfielder", 0.2, 0.44),
      p(8, "centralMidfielder", 0.5, 0.48),
      p(9, "centralMidfielder", 0.8, 0.44),
      p(10, "striker", 0.33, 0.16),
      p(11, "striker", 0.67, 0.16),
    ],
  },
  {
    id: "foot11_541",
    sport: "football",
    positions: [
      p(1, "goalkeeper", 0.5, 0.9),
      p(2, "leftWingBack", 0.1, 0.62),
      p(3, "centreBack", 0.3, 0.72),
      p(4, "centreBack", 0.5, 0.74),
      p(5, "centreBack", 0.7, 0.72),
      p(6, "rightWingBack", 0.9, 0.62),
      p(7, "leftMidfielder", 0.12, 0.42),
      p(8, "centralMidfielder", 0.37, 0.47),
      p(9, "centralMidfielder", 0.63, 0.47),
      p(10, "rightMidfielder", 0.88, 0.42),
      p(11, "striker", 0.5, 0.16),
    ],
  },
  {
    id: "foot11_523",
    sport: "football",
    positions: [
      p(1, "goalkeeper", 0.5, 0.9),
      p(2, "leftWingBack", 0.1, 0.62),
      p(3, "centreBack", 0.3, 0.72),
      p(4, "centreBack", 0.5, 0.74),
      p(5, "centreBack", 0.7, 0.72),
      p(6, "rightWingBack", 0.9, 0.62),
      p(7, "centralMidfielder", 0.33, 0.48),
      p(8, "centralMidfielder", 0.67, 0.48),
      p(9, "leftWinger", 0.17, 0.21),
      p(10, "striker", 0.5, 0.14),
      p(11, "rightWinger", 0.83, 0.21),
    ],
  },
  {
    id: "foot8_331",
    sport: "football",
    positions: [
      p(1, "goalkeeper", 0.5, 0.88),
      p(2, "leftBack", 0.18, 0.66),
      p(3, "centreBack", 0.5, 0.7),
      p(4, "rightBack", 0.82, 0.66),
      p(5, "leftMidfielder", 0.18, 0.42),
      p(6, "centralMidfielder", 0.5, 0.45),
      p(7, "rightMidfielder", 0.82, 0.42),
      p(8, "striker", 0.5, 0.17),
    ],
  },
  {
    id: "foot8_322",
    sport: "football",
    positions: [
      p(1, "goalkeeper", 0.5, 0.88),
      p(2, "leftBack", 0.18, 0.66),
      p(3, "centreBack", 0.5, 0.7),
      p(4, "rightBack", 0.82, 0.66),
      p(5, "centralMidfielder", 0.33, 0.45),
      p(6, "centralMidfielder", 0.67, 0.45),
      p(7, "striker", 0.33, 0.18),
      p(8, "striker", 0.67, 0.18),
    ],
  },
  {
    id: "foot8_232",
    sport: "football",
    positions: [
      p(1, "goalkeeper", 0.5, 0.88),
      p(2, "centreBack", 0.3, 0.68),
      p(3, "centreBack", 0.7, 0.68),
      p(4, "leftMidfielder", 0.15, 0.44),
      p(5, "centralMidfielder", 0.5, 0.47),
      p(6, "rightMidfielder", 0.85, 0.44),
      p(7, "striker", 0.33, 0.18),
      p(8, "striker", 0.67, 0.18),
    ],
  },
  {
    id: "foot8_3121",
    sport: "football",
    positions: [
      p(1, "goalkeeper", 0.5, 0.88),
      p(2, "leftBack", 0.18, 0.68),
      p(3, "centreBack", 0.5, 0.72),
      p(4, "rightBack", 0.82, 0.68),
      p(5, "defensiveMidfielder", 0.5, 0.52),
      p(6, "leftAttackingMidfielder", 0.2, 0.36),
      p(7, "rightAttackingMidfielder", 0.8, 0.36),
      p(8, "striker", 0.5, 0.16),
    ],
  },
  {
    id: "foot5_121",
    sport: "football",
    positions: [
      p(1, "goalkeeper", 0.5, 0.86),
      p(2, "centreBack", 0.5, 0.64),
      p(3, "leftMidfielder", 0.2, 0.42),
      p(4, "rightMidfielder", 0.8, 0.42),
      p(5, "striker", 0.5, 0.18),
    ],
  },
  {
    id: "foot5_22",
    sport: "football",
    positions: [
      p(1, "goalkeeper", 0.5, 0.86),
      p(2, "centreBack", 0.3, 0.62),
      p(3, "centreBack", 0.7, 0.62),
      p(4, "striker", 0.3, 0.24),
      p(5, "striker", 0.7, 0.24),
    ],
  },
  {
    id: "foot5_211",
    sport: "football",
    positions: [
      p(1, "goalkeeper", 0.5, 0.86),
      p(2, "centreBack", 0.3, 0.64),
      p(3, "centreBack", 0.7, 0.64),
      p(4, "centralMidfielder", 0.5, 0.43),
      p(5, "striker", 0.5, 0.18),
    ],
  },
  {
    id: "foot5_112",
    sport: "football",
    positions: [
      p(1, "goalkeeper", 0.5, 0.86),
      p(2, "centreBack", 0.5, 0.66),
      p(3, "centralMidfielder", 0.5, 0.45),
      p(4, "striker", 0.3, 0.19),
      p(5, "striker", 0.7, 0.19),
    ],
  },
];

const RUGBY_FORMATIONS: LineupFormation[] = [
  {
    id: "rugby15",
    sport: "rugby",
    positions: [
      p(1, "rugbyLooseheadProp", 0.3, 0.09, 1),
      p(2, "rugbyHooker", 0.5, 0.09, 2),
      p(3, "rugbyTightheadProp", 0.7, 0.09, 3),
      p(4, "rugbyLock", 0.39, 0.23, 4),
      p(5, "rugbyLock", 0.61, 0.23, 5),
      p(6, "rugbyBlindsideFlanker", 0.15, 0.26, 6),
      p(7, "rugbyOpensideFlanker", 0.85, 0.26, 7),
      p(8, "rugbyNumberEight", 0.5, 0.37, 8),
      p(9, "rugbyScrumHalf", 0.33, 0.5, 9),
      p(10, "rugbyFlyHalf", 0.67, 0.52, 10),
      p(11, "rugbyLeftWing", 0.1, 0.68, 11),
      p(12, "rugbyInsideCentre", 0.37, 0.66, 12),
      p(13, "rugbyOutsideCentre", 0.63, 0.66, 13),
      p(14, "rugbyRightWing", 0.9, 0.68, 14),
      p(15, "rugbyFullback", 0.5, 0.86, 15),
    ],
  },
  {
    id: "rugby7",
    sport: "rugby",
    positions: [
      p(1, "rugbyLooseheadProp", 0.28, 0.15, 1),
      p(2, "rugbyHooker", 0.5, 0.15, 2),
      p(3, "rugbyTightheadProp", 0.72, 0.15, 3),
      p(4, "rugbyScrumHalf", 0.4, 0.4, 4),
      p(5, "rugbyFlyHalf", 0.62, 0.52, 5),
      p(6, "rugbyInsideCentre", 0.3, 0.66, 6),
      p(7, "rugbyRightWing", 0.8, 0.74, 7),
    ],
  },
];

const HANDBALL_FORMATIONS: LineupFormation[] = [
  {
    id: "hand7",
    sport: "handball",
    positions: [
      p(1, "handGoalkeeper", 0.5, 0.88),
      p(2, "handLeftWing", 0.1, 0.22),
      p(3, "handLeftBack", 0.26, 0.5),
      p(4, "handCentreBack", 0.5, 0.58),
      p(5, "handRightBack", 0.74, 0.5),
      p(6, "handRightWing", 0.9, 0.22),
      p(7, "handPivot", 0.5, 0.24),
    ],
  },
  {
    id: "hand7_2piv",
    sport: "handball",
    positions: [
      p(1, "handGoalkeeper", 0.5, 0.88),
      p(2, "handLeftWing", 0.1, 0.22),
      p(3, "handLeftBack", 0.3, 0.52),
      p(4, "handPivot", 0.37, 0.24),
      p(5, "handRightBack", 0.7, 0.52),
      p(6, "handRightWing", 0.9, 0.22),
      p(7, "handPivot", 0.63, 0.24),
    ],
  },
];

const BASKETBALL_FORMATIONS: LineupFormation[] = [
  {
    id: "basket5",
    sport: "basketball",
    positions: [
      p(1, "basketPointGuard", 0.5, 0.78),
      p(2, "basketShootingGuard", 0.83, 0.56),
      p(3, "basketSmallForward", 0.17, 0.5),
      p(4, "basketPowerForward", 0.68, 0.27),
      p(5, "basketCenter", 0.34, 0.22),
    ],
  },
  {
    id: "basket5_41",
    sport: "basketball",
    positions: [
      p(1, "basketPointGuard", 0.32, 0.74),
      p(2, "basketShootingGuard", 0.68, 0.74),
      p(3, "basketSmallForward", 0.12, 0.3),
      p(4, "basketPowerForward", 0.88, 0.3),
      p(5, "basketCenter", 0.5, 0.22),
    ],
  },
];

/**
 * Formations proposées pour le sport (la première est celle par défaut).
 * Vide pour le volley, qui garde son demi-terrain à zones.
 */
export function lineupFormationsFor(sport: LineupSport): LineupFormation[] {
  switch (sport) {
    case "volleyball":
      return [];
    case "football":
      return FOOTBALL_FORMATIONS;
    case "rugby":
      return RUGBY_FORMATIONS;
    case "handball":
      return HANDBALL_FORMATIONS;
    case "basketball":
      return BASKETBALL_FORMATIONS;
  }
}

/** Formation `formationId` du sport, sinon la formation par défaut ; `null` pour le volley. */
export function resolveLineupFormation(sport: LineupSport, formationId: string | null | undefined): LineupFormation | null {
  const formations = lineupFormationsFor(sport);
  if (formations.length === 0) return null;
  return formations.find((f) => f.id === formationId) ?? formations[0];
}

/** Nombre de titulaires de la formation. */
export function formationSlotCount(formation: LineupFormation): number {
  return formation.positions.length;
}

/** Case `slot` de la formation, ou `null` si elle n'existe pas. */
export function positionOf(formation: LineupFormation, slot: number): LineupPosition | null {
  return formation.positions.find((position) => position.slot === slot) ?? null;
}

const POSITION_SHORT_LABELS: Partial<Record<LineupPositionRole, string>> = {
  goalkeeper: "G",
  leftBack: "DG",
  centreBack: "DC",
  rightBack: "DD",
  leftWingBack: "DLG",
  rightWingBack: "DLD",
  defensiveMidfielder: "MDC",
  leftMidfielder: "MG",
  centralMidfielder: "MC",
  rightMidfielder: "MD",
  attackingMidfielder: "MOC",
  leftAttackingMidfielder: "MOG",
  rightAttackingMidfielder: "MOD",
  leftWinger: "AG",
  rightWinger: "AD",
  striker: "BU",
  handGoalkeeper: "GB",
  handLeftWing: "AiG",
  handLeftBack: "ArG",
  handCentreBack: "DC",
  handRightBack: "ArD",
  handRightWing: "AiD",
  handPivot: "PIV",
  basketPointGuard: "MEN",
  basketShootingGuard: "ARR",
  basketSmallForward: "AIL",
  basketPowerForward: "AF",
  basketCenter: "PIV",
};

const POSITION_FULL_LABELS: Record<LineupPositionRole, string> = {
  goalkeeper: "Gardien",
  leftBack: "Défenseur gauche",
  centreBack: "Défenseur central",
  rightBack: "Défenseur droit",
  leftWingBack: "Piston gauche",
  rightWingBack: "Piston droit",
  defensiveMidfielder: "Milieu défensif",
  leftMidfielder: "Milieu gauche",
  centralMidfielder: "Milieu central",
  rightMidfielder: "Milieu droit",
  attackingMidfielder: "Milieu offensif",
  leftAttackingMidfielder: "Milieu offensif gauche",
  rightAttackingMidfielder: "Milieu offensif droit",
  leftWinger: "Ailier gauche",
  rightWinger: "Ailier droit",
  striker: "Buteur",
  rugbyLooseheadProp: "Pilier gauche",
  rugbyHooker: "Talonneur",
  rugbyTightheadProp: "Pilier droit",
  rugbyLock: "Deuxième ligne",
  rugbyBlindsideFlanker: "Troisième ligne aile",
  rugbyOpensideFlanker: "Troisième ligne aile",
  rugbyNumberEight: "Troisième ligne centre",
  rugbyScrumHalf: "Demi de mêlée",
  rugbyFlyHalf: "Demi d’ouverture",
  rugbyLeftWing: "Ailier gauche",
  rugbyInsideCentre: "Premier centre",
  rugbyOutsideCentre: "Second centre",
  rugbyRightWing: "Ailier droit",
  rugbyFullback: "Arrière",
  handGoalkeeper: "Gardien",
  handLeftWing: "Ailier gauche",
  handLeftBack: "Arrière gauche",
  handCentreBack: "Demi-centre",
  handRightBack: "Arrière droit",
  handRightWing: "Ailier droit",
  handPivot: "Pivot",
  basketPointGuard: "Meneur",
  basketShootingGuard: "Arrière",
  basketSmallForward: "Ailier",
  basketPowerForward: "Ailier fort",
  basketCenter: "Pivot",
};

/** Nom complet d'un poste (lecteur d'écran, info-bulle). */
export function positionFullLabel(role: LineupPositionRole): string {
  return POSITION_FULL_LABELS[role];
}

/**
 * Libellé court d'un poste sous le jeton (`BU`, `DC`) ; à défaut
 * d'abréviation (rugby : le numéro tient lieu de poste), le nom complet.
 */
export function positionShortLabel(role: LineupPositionRole): string {
  return POSITION_SHORT_LABELS[role] ?? POSITION_FULL_LABELS[role];
}

const FORMATION_LABELS: Record<string, string> = {
  foot11_433: "4-3-3",
  foot11_433_def: "4-3-3 défensif",
  foot11_433_off: "4-3-3 offensif",
  foot11_442: "4-4-2",
  foot11_442_diamond: "4-4-2 losange",
  foot11_4411: "4-4-1-1",
  foot11_4141: "4-1-4-1",
  foot11_451: "4-5-1",
  foot11_4231: "4-2-3-1",
  foot11_4321: "4-3-2-1",
  foot11_4312: "4-3-1-2",
  foot11_4222: "4-2-2-2",
  foot11_424: "4-2-4",
  foot11_343: "3-4-3",
  foot11_3412: "3-4-1-2",
  foot11_3421: "3-4-2-1",
  foot11_352: "3-5-2",
  foot11_532: "5-3-2",
  foot11_541: "5-4-1",
  foot11_523: "5-2-3",
  foot8_331: "Foot à 8 · 3-3-1",
  foot8_322: "Foot à 8 · 3-2-2",
  foot8_232: "Foot à 8 · 2-3-2",
  foot8_3121: "Foot à 8 · 3-1-2-1",
  foot5_121: "Foot à 5 · 1-2-1",
  foot5_22: "Foot à 5 · 2-2",
  foot5_211: "Foot à 5 · 2-1-1",
  foot5_112: "Foot à 5 · 1-1-2",
  rugby15: "XV",
  rugby7: "Rugby à 7",
  hand7: "1 pivot",
  hand7_2piv: "2 pivots",
  basket5: "3 extérieurs · 2 intérieurs",
  basket5_41: "4 extérieurs · 1 intérieur",
};

/** Libellé d'une formation (pastille et liste de choix), l'id si inconnue. */
export function formationLabel(formation: LineupFormation): string {
  return FORMATION_LABELS[formation.id] ?? formation.id;
}
