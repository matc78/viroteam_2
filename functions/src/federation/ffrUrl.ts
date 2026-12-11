/**
 * Lien FFR (monclubhouse) d'une poule : validation et URLs canoniques.
 *
 * On n'appelle jamais l'URL brute collée par l'utilisateur : on en extrait
 * niveau / ligue / compétition / phase / poule puis on reconstruit les URLs.
 */

import type { FederationProviderId } from "./federationTypes";

export const FFR_PROVIDER: FederationProviderId = "ffr";

const FFR_HOST = "monclubhouse.ffr.fr";
const FFR_BASE = "https://monclubhouse.ffr.fr";
/** Segment (ligue / compétition / phase) : pas de préfixe `match` (pages rencontre). */
const FFR_PATH =
  /^\/(?:regionales\/((?!match)[a-z0-9-]+)|nationales)\/((?!match)[a-z0-9-]+)\/((?!match)[a-z0-9-]+?)-(\d+)(?:\/(\d+))?(?:\/(?:classements|calendrier-resultats))?\/?$/;

/** Niveau de compétition FFR. */
export type FfrLevel = "regionales" | "nationales";

/** Poule FFR identifiée par un lien monclubhouse. */
export type FfrPoolRef = {
  level: FfrLevel;
  /** Non nul si et seulement si `level === "regionales"`. */
  league: string | null;
  competition: string;
  phaseSlug: string;
  phaseId: string;
  pool: string | null;
};

/**
 * Lit un lien de poule FFR (page poule, classements ou calendrier-résultats).
 * Retourne `null` si le lien n'est pas une page de poule monclubhouse valide.
 */
export function parseFfrUrl(raw: unknown): FfrPoolRef | null {
  if (typeof raw !== "string") return null;
  let url: URL;
  try {
    url = new URL(raw.trim());
  } catch {
    return null;
  }
  if (url.protocol !== "https:" && url.protocol !== "http:") return null;
  if (url.hostname.toLowerCase() !== FFR_HOST) return null;
  if (url.pathname.includes("..") || /%2f/i.test(url.pathname)) return null;
  const match = FFR_PATH.exec(url.pathname);
  if (!match) return null;
  const league = match[1] ?? null;
  const level: FfrLevel = league !== null ? "regionales" : "nationales";
  return {
    level,
    league,
    competition: match[2],
    phaseSlug: match[3],
    phaseId: match[4],
    pool: match[5] ?? null,
  };
}

/** Préfixe commun aux URLs monclubhouse d'une phase / poule. */
function poolBase(ref: FfrPoolRef): string {
  const levelPath =
    ref.level === "regionales" ? `regionales/${ref.league}` : "nationales";
  const phasePath = `${ref.competition}/${ref.phaseSlug}-${ref.phaseId}`;
  const poolPath = ref.pool !== null ? `/${ref.pool}` : "";
  return `${FFR_BASE}/${levelPath}/${phasePath}${poolPath}`;
}

/** URL publique canonique de la page de la poule (sans suffixe). */
export function ffrPoolUrl(ref: FfrPoolRef): string {
  return poolBase(ref);
}

/** URL publique de la page classements de la poule. */
export function ffrStandingsUrl(ref: FfrPoolRef): string {
  return `${poolBase(ref)}/classements`;
}

/** URL publique de la page calendrier-résultats de la poule. */
export function ffrCalendarUrl(ref: FfrPoolRef): string {
  return `${poolBase(ref)}/calendrier-resultats`;
}

/** Clé stable d'une poule (cache par exécution, logs). */
export function ffrPoolKey(ref: FfrPoolRef): string {
  return `${FFR_PROVIDER}|${ref.phaseId}|${ref.pool ?? "-"}`;
}
