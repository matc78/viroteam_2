import type { LineupFormation, LineupPosition, LineupPositionRole, LineupSport } from "./lineupFormationTypes";
import { FOOTBALL_FORMATIONS } from "./lineupFootballFormations";
import { BASKETBALL_FORMATIONS, HANDBALL_FORMATIONS, RUGBY_FORMATIONS } from "./lineupTeamFormations";

export type { LineupFormation, LineupPosition, LineupPositionRole, LineupSport } from "./lineupFormationTypes";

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
