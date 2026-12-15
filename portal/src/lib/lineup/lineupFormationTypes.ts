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

/** Raccourci de déclaration d'une case. */
export function p(slot: number, role: LineupPositionRole, x: number, y: number, number: number | null = null): LineupPosition {
  return { slot, role, x, y, number };
}
