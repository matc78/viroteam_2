import { parisIsoDate } from "./lockerSeason";

/**
 * Logique pure du clicker « Le doigt d'or » (une partie par semaine ISO
 * Europe/Paris, par compte et par club). Les callables minces vivent dans
 * `lockerClickerCallables.ts` ; ce module n'importe pas firebase-admin pour
 * rester testable avec `node --test`.
 */

/** Durée de partie acceptée (ms) : 10 s de taps, avec de la marge réseau. */
export const CLICKER_MIN_DURATION_MS = 9_500;
export const CLICKER_MAX_DURATION_MS = 12_000;
/** Garde-fou autoclicker : 20 taps par seconde sur 10 s. */
export const CLICKER_MAX_TAPS = 200;

/** Raisons (`details.reason`) des refus de `startLockerClicker` / `submitLockerClicker`. */
export const CLICKER_REFUSAL = {
  notAPlayer: "not_a_player",
  alreadyPlayed: "already_played",
  unknownGame: "unknown_game",
  alreadySubmitted: "already_submitted",
} as const;

export type ClickerRefusal = (typeof CLICKER_REFUSAL)[keyof typeof CLICKER_REFUSAL];

const DAY_MS = 24 * 60 * 60 * 1000;

/**
 * Semaine ISO de l'instant `now` en heure de Paris, au format `YYYY-Www`
 * (« 2026-W51 ») : une semaine commence le lundi à 0 h (Paris), l'année est
 * l'année ISO (le 31 décembre peut être en semaine 1 de l'année suivante).
 */
export function parisIsoWeekKey(now: Date): string {
  const [y, m, d] = parisIsoDate(now).split("-").map(Number);
  const day = new Date(Date.UTC(y, m - 1, d));
  // Lundi = 1 … dimanche = 7 ; le jeudi de la semaine porte l'année ISO.
  const weekday = day.getUTCDay() || 7;
  const thursday = new Date(day.getTime() + (4 - weekday) * DAY_MS);
  const isoYear = thursday.getUTCFullYear();
  const firstJanuary = Date.UTC(isoYear, 0, 1);
  const week = Math.floor((thursday.getTime() - firstJanuary) / DAY_MS / 7) + 1;
  return `${isoYear}-W${String(week).padStart(2, "0")}`;
}

/**
 * Score recevable : `taps` entier entre 0 et [CLICKER_MAX_TAPS], `durationMs`
 * fini dans [[CLICKER_MIN_DURATION_MS], [CLICKER_MAX_DURATION_MS]].
 */
export function validateClickerScore(score: { taps: unknown; durationMs: unknown }): boolean {
  const { taps, durationMs } = score;
  if (typeof taps !== "number" || !Number.isInteger(taps)) return false;
  if (taps < 0 || taps > CLICKER_MAX_TAPS) return false;
  if (typeof durationMs !== "number" || !Number.isFinite(durationMs)) return false;
  return durationMs >= CLICKER_MIN_DURATION_MS && durationMs <= CLICKER_MAX_DURATION_MS;
}

/** État utile de `clubs/{clubId}/lockerClicker/{memberId}`. */
export interface ClickerState {
  lastWeek: string | null;
  gameId: string | null;
  gameSubmitted: boolean;
  best: number;
  bestAt: Date | null;
  seasonKey: string | null;
}

function toDate(value: unknown): Date | null {
  if (value instanceof Date) return value;
  if (value && typeof (value as { toDate?: unknown }).toDate === "function") {
    return (value as { toDate: () => Date }).toDate();
  }
  return null;
}

/** Lit un document `lockerClicker/{memberId}` (absent → `null`). */
export function parseClickerState(data: Record<string, unknown> | undefined): ClickerState | null {
  if (!data) return null;
  return {
    lastWeek: typeof data.lastWeek === "string" ? data.lastWeek : null,
    gameId: typeof data.gameId === "string" ? data.gameId : null,
    gameSubmitted: data.gameSubmitted === true,
    best: typeof data.best === "number" && Number.isFinite(data.best) ? data.best : 0,
    bestAt: toDate(data.bestAt),
    seasonKey: typeof data.seasonKey === "string" ? data.seasonKey : null,
  };
}

/** Refus éventuel d'un lancement : la partie de la semaine `weekKey` est déjà consommée. */
export function startRefusal(state: ClickerState | null, weekKey: string): ClickerRefusal | null {
  return state?.lastWeek === weekKey ? CLICKER_REFUSAL.alreadyPlayed : null;
}

/**
 * Refus éventuel d'une soumission : `gameId` différent de la dernière partie
 * lancée, ou partie déjà soumise. Une partie lancée dimanche soir et soumise
 * après minuit reste recevable (même `gameId`).
 */
export function submitRefusal(state: ClickerState | null, gameId: string): ClickerRefusal | null {
  if (!state || state.gameId === null || state.gameId !== gameId) return CLICKER_REFUSAL.unknownGame;
  if (state.gameSubmitted) return CLICKER_REFUSAL.alreadySubmitted;
  return null;
}

/** Record de saison après une partie. */
export interface NextRecord {
  /** Meilleur score de la saison `seasonKey` après la partie (0 si aucun). */
  best: number;
  bestAt: Date | null;
  /** `true` si le record progresse : seul cas où record perso et équipes sont écrits. */
  improved: boolean;
}

/**
 * Record perso après une partie de score `score` (`null` = score refusé) à
 * l'instant `at`. Un record d'une autre saison ne compte plus : la nouvelle
 * saison repart de zéro. Le record ne change que s'il progresse strictement
 * (un score de 0 n'est jamais un record).
 */
export function nextRecord(
  current: Pick<ClickerState, "best" | "bestAt" | "seasonKey"> | null,
  score: { taps: number; at: Date } | null,
  seasonKey: string
): NextRecord {
  const sameSeason = current !== null && current.seasonKey === seasonKey && current.best > 0;
  const best = sameSeason ? current.best : 0;
  const bestAt = sameSeason ? current.bestAt : null;
  if (score !== null && score.taps > best) {
    return { best: score.taps, bestAt: score.at, improved: true };
  }
  return { best, bestAt, improved: false };
}

/** Entrée de `lockerStats/{teamId}/clicker/records.entries`. */
export interface ClickerTeamEntry {
  best: number;
  at: Date;
  name: string;
  photoUrl: string | null;
}

/**
 * Entrées des records d'une équipe pour la saison `seasonKey` : celles du
 * document si sa clé de saison correspond (sinon aucune), meilleur > 0 seulement.
 */
export function seasonEntries(
  data: Record<string, unknown> | undefined,
  seasonKey: string
): Record<string, Record<string, unknown>> {
  if (!data || data.seasonKey !== seasonKey) return {};
  const raw = data.entries;
  if (!raw || typeof raw !== "object") return {};
  const entries: Record<string, Record<string, unknown>> = {};
  for (const [memberId, value] of Object.entries(raw as Record<string, unknown>)) {
    if (!value || typeof value !== "object") continue;
    const best = (value as { best?: unknown }).best;
    if (typeof best === "number" && Number.isFinite(best) && best > 0) {
      entries[memberId] = value as Record<string, unknown>;
    }
  }
  return entries;
}

/**
 * Rang « compétition » (1, 1, 3) de `memberId` sur le meilleur score
 * décroissant parmi `bests`, après y avoir placé `best` pour lui ; `null`
 * s'il n'a pas de record (`best <= 0`).
 */
export function clickerRank(bests: Record<string, number>, memberId: string, best: number): number | null {
  if (best <= 0) return null;
  let ahead = 0;
  for (const [id, value] of Object.entries(bests)) {
    if (id !== memberId && value > best) ahead += 1;
  }
  return ahead + 1;
}

/**
 * Index, dans `teamIds` (équipes où joue le compte), de l'équipe où calculer
 * le rang renvoyé : `requestedTeamId` (feuille ouverte côté app) s'il y joue,
 * sinon sa première équipe (0).
 */
export function clickerRankTeamIndex(teamIds: string[], requestedTeamId: unknown): number {
  if (typeof requestedTeamId !== "string") return 0;
  const index = teamIds.indexOf(requestedTeamId);
  return index < 0 ? 0 : index;
}
