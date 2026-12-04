/**
 * Lien FFHandball d'une poule : validation et URLs canoniques.
 *
 * On n'appelle jamais l'URL brute collée par l'utilisateur : on en extrait
 * saison / niveau / compétition / poule puis on reconstruit les URLs du site.
 */

import type { FederationProviderId } from "./federationTypes";

export const FFHB_PROVIDER: FederationProviderId = "ffhb";

const FFHB_HOSTS = new Set(["www.ffhandball.fr", "ffhandball.fr"]);
const FFHB_BASE = "https://www.ffhandball.fr/competitions";
const FFHB_ICS_BASE = "https://competition-calendar.ffhandball.fr";
const FFHB_PATH =
  /^\/competitions\/(saison-(\d{4})-(\d{4})-\d+)\/(departemental|regional|national)\/([a-z0-9-]+-(\d+))\/poule-(\d+)(?:\/(?:journee-\d+|classements))?\/?$/;

/** Niveau de compétition FFHandball. */
export type FfhbLevel = "departemental" | "regional" | "national";

/** Poule FFHandball identifiée par un lien. */
export type FfhbPoolRef = {
  seasonSlug: string;
  level: FfhbLevel;
  competition: string;
  competitionId: string;
  pool: string;
};

/**
 * Lit un lien de poule FFHandball (page poule, journée ou classements).
 * Retourne `null` si le lien n'est pas une page de poule FFHandball valide.
 */
export function parseFfhbUrl(raw: unknown): FfhbPoolRef | null {
  if (typeof raw !== "string") return null;
  let url: URL;
  try {
    url = new URL(raw.trim());
  } catch {
    return null;
  }
  if (url.protocol !== "https:" && url.protocol !== "http:") return null;
  if (!FFHB_HOSTS.has(url.hostname.toLowerCase())) return null;
  if (url.pathname.includes("..") || /%2f/i.test(url.pathname)) return null;
  const match = FFHB_PATH.exec(url.pathname);
  if (!match) return null;
  return {
    seasonSlug: match[1],
    level: match[4] as FfhbLevel,
    competition: match[5],
    competitionId: match[6],
    pool: match[7],
  };
}

/** Préfixe `saison/niveau/compétition` commun aux URLs du site. */
function competitionBase(ref: FfhbPoolRef): string {
  return `${FFHB_BASE}/${ref.seasonSlug}/${ref.level}/${ref.competition}`;
}

/** URL publique canonique de la page de la poule. */
export function ffhbPoolUrl(ref: FfhbPoolRef): string {
  return `${competitionBase(ref)}/poule-${ref.pool}/`;
}

/** URL publique de la page d'une équipe (`extEquipeId` = identifiant FFHandball). */
export function ffhbTeamUrl(ref: FfhbPoolRef, extEquipeId: string): string {
  return `${competitionBase(ref)}/equipe-${extEquipeId}/`;
}

/** URL de l'export ICS du calendrier d'une structure dans la compétition. */
export function ffhbIcsUrl(ref: FfhbPoolRef, extStructureId: string): string {
  return `${FFHB_ICS_BASE}/c-${ref.competitionId}/s-${extStructureId}.ics`;
}

/** Libellé de saison de la forme `2026/2027`. */
export function ffhbSeasonLabel(ref: FfhbPoolRef): string {
  const match = /^saison-(\d{4})-(\d{4})-\d+$/.exec(ref.seasonSlug);
  return match ? `${match[1]}/${match[2]}` : ref.seasonSlug;
}

/** Clé stable d'une poule (cache par exécution, logs). */
export function ffhbPoolKey(ref: FfhbPoolRef): string {
  return `${FFHB_PROVIDER}|${ref.seasonSlug}|${ref.competitionId}|${ref.pool}`;
}
