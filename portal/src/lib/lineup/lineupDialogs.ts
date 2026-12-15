import { lineupCopy } from "@/lib/copy/lineupCopy";
import { formationSlotCount, type LineupFormation } from "@/lib/lineup/lineupFormations";
import { lineupNameKey } from "@/lib/lineup/lineupLogic";
import { lineupFilledCount, type SavedLineup } from "@/lib/lineup/lineupTypes";
import type { StatusTone } from "@/components/ui/StatusBadge";

/** Longueur maximale d'un nom de compo (les règles Firestore la revérifient). */
export const LINEUP_NAME_MAX_LENGTH = 40;

/** Clé `localStorage` : ne plus demander confirmation avant d'effacer la compo. */
export const LINEUP_SKIP_CLEAR_CONFIRM_KEY = "viro.lineup.skipClearConfirm";

/** `true` si le nom, une fois trimé, fait 1 à 40 caractères. */
export function isValidLineupName(name: string): boolean {
  const length = name.trim().length;
  return length >= 1 && length <= LINEUP_NAME_MAX_LENGTH;
}

/** Compo de la liste portant le même nom normalisé que `name`, sinon `null`. */
export function findLineupByName(lineups: readonly SavedLineup[], name: string): SavedLineup | null {
  const key = lineupNameKey(name);
  return lineups.find((lineup) => lineup.nameKey === key) ?? null;
}

/** `true` si l'utilisateur a choisi « Effacer, ne plus demander » (stockage absent ou en erreur : `false`). */
export function skipClearConfirm(storage: Pick<Storage, "getItem"> | null): boolean {
  try {
    return storage?.getItem(LINEUP_SKIP_CLEAR_CONFIRM_KEY) === "true";
  } catch {
    return false;
  }
}

/** Mémorise « ne plus demander » ; sans effet (et sans erreur) si le stockage est indisponible. */
export function setSkipClearConfirm(storage: Pick<Storage, "setItem"> | null): void {
  try {
    storage?.setItem(LINEUP_SKIP_CLEAR_CONFIRM_KEY, "true");
  } catch {
    // Stockage plein ou bloqué : la confirmation restera simplement demandée.
  }
}

/** Alertes d'une tuile (« 1 non dispo », « 2 non confirmés »), absentes à 0. */
export function savedLineupWarningLabels(warnings: {
  unavailable: number;
  unconfirmed: number;
}): { tone: StatusTone; label: string }[] {
  return [
    ...(warnings.unavailable > 0
      ? [{ tone: "danger" as const, label: lineupCopy.unavailableBadge(warnings.unavailable) }]
      : []),
    ...(warnings.unconfirmed > 0
      ? [{ tone: "warning" as const, label: lineupCopy.unconfirmedBadge(warnings.unconfirmed) }]
      : []),
  ];
}

/** Compteur de cases remplies d'une compo (`3/6`, `6/6 (+ libéro)`, `9/11`). */
export function savedLineupFilledLabel(lineup: SavedLineup, formation: LineupFormation | null): string {
  const total = formation === null ? 6 : formationSlotCount(formation);
  return lineupCopy.filledBadge(lineupFilledCount(lineup.slots, total), lineup.slots.liberoId !== null, total);
}

/** `localStorage` du navigateur, ou `null` côté serveur ou si l'accès est bloqué. */
export function lineupBrowserStorage(): Storage | null {
  try {
    return typeof window === "undefined" ? null : window.localStorage;
  } catch {
    return null;
  }
}
