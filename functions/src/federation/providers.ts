/**
 * Registre des fournisseurs fédéraux (FFVB, FFHandball, FFR) : chaque fournisseur
 * sait lire un lien, relire sa référence sur `teams.federation` et lire les
 * données d'une poule. Le reste de la synchro ne dépend que de cette interface.
 */

import type { FederationProviderId, PoolData, PoolTeam } from "./federationTypes";
import { fetchFfhbPoolCached, fetchFfhbSyncData } from "./ffhbFetch";
import {
  ffhbPoolUrl,
  ffhbSeasonLabel,
  parseFfhbUrl,
  type FfhbLevel,
  type FfhbPoolRef,
} from "./ffhbUrl";
import { fetchFfrPoolCached, fetchFfrSyncData } from "./ffrFetch";
import {
  ffrPoolUrl,
  parseFfrUrl,
  type FfrLevel,
  type FfrPoolRef,
} from "./ffrUrl";
import { fetchFfvbPoolCached, type PoolCache } from "./ffvbFetch";
import { enrichMatchVenues } from "./ffvbMatchSheet";
import { ffvbCalendarUrl, parseFfvbUrl, type FfvbPoolRef } from "./ffvbUrl";

/** Champs communs du lien fédération d'une équipe, quel que soit le fournisseur. */
export type FederationLinkBase = {
  provider: FederationProviderId;
  teamKey: string;
  teamName: string;
  linkedBy: string | null;
  excludedMemberIds: string[];
};

/** Un fournisseur fédéral, paramétré par le type de sa référence de poule. */
export interface FederationProvider<Ref> {
  id: FederationProviderId;
  /** Libellé court affiché dans les erreurs (« FFVB », « FFHandball »). */
  label: string;
  /** Clés de sport normalisées acceptées (`volley`, `handball`). */
  sportKeys: string[];
  parseUrl(raw: unknown): Ref | null;
  canonicalUrl(ref: Ref): string;
  /** Classement + équipes de la poule (aperçu et liaison). */
  fetchPool(ref: Ref, cache: PoolCache): Promise<PoolData>;
  /** Champs propres au fournisseur écrits sur `teams.federation` à la liaison. */
  linkFields(ref: Ref, team: PoolTeam): Record<string, unknown>;
  /** Relit la référence depuis `teams.federation` ; `null` si incomplète. */
  readRef(raw: Record<string, unknown>): Ref | null;
  /** Données de synchro : classement + matchs de l'équipe, salles enrichies. */
  fetchSyncData(params: {
    ref: Ref;
    raw: Record<string, unknown>;
    teamKey: string;
    cache: PoolCache;
    previousVenues: Map<string, string | null>;
  }): Promise<PoolData>;
}

/** Valeur texte d'un champ, `""` si absent ou non textuel. */
function text(value: unknown): string {
  return typeof value === "string" ? value : "";
}

/** Identifiant externe numérique, `""` s'il est absent ou non conforme (lien alors incomplet). */
function numericId(value: unknown): string {
  const id = text(value);
  return FFHB_EXT_ID.test(id) ? id : "";
}

const ffvb: FederationProvider<FfvbPoolRef> = {
  id: "ffvb",
  label: "FFVB",
  sportKeys: ["volley"],
  parseUrl: parseFfvbUrl,
  canonicalUrl: ffvbCalendarUrl,
  fetchPool: (ref, cache) => fetchFfvbPoolCached(cache, ref),
  linkFields: (ref) => ({ season: ref.season, codent: ref.codent, pool: ref.pool }),
  readRef(raw) {
    const season = text(raw.season);
    const codent = text(raw.codent);
    const pool = text(raw.pool);
    return season && codent && pool ? { season, codent, pool } : null;
  },
  async fetchSyncData({ ref, cache, previousVenues }) {
    const pool = await fetchFfvbPoolCached(cache, ref);
    // Adresse complète via fiche match PDF (le CSV ne donne que le nom de salle).
    const matches = await enrichMatchVenues(pool.matches, ref, previousVenues);
    return { ...pool, matches };
  },
};

/** Identifiant externe FFHandball : numérique uniquement (il est injecté dans des URL). */
const FFHB_EXT_ID = /^\d+$/;

const FFHB_LEVELS: readonly string[] = ["departemental", "regional", "national"];

const ffhb: FederationProvider<FfhbPoolRef> = {
  id: "ffhb",
  label: "FFHandball",
  sportKeys: ["handball"],
  parseUrl: parseFfhbUrl,
  canonicalUrl: ffhbPoolUrl,
  fetchPool: (ref, cache) => fetchFfhbPoolCached(cache, ref),
  linkFields: (ref, team) => ({
    season: ffhbSeasonLabel(ref),
    seasonSlug: ref.seasonSlug,
    level: ref.level,
    competition: ref.competition,
    competitionId: ref.competitionId,
    pool: ref.pool,
    extTeamId: numericId(team.externalIds?.extEquipeId),
    extStructureId: numericId(team.externalIds?.extStructureId),
  }),
  readRef(raw) {
    const seasonSlug = text(raw.seasonSlug);
    const level = text(raw.level);
    const competition = text(raw.competition);
    const competitionId = text(raw.competitionId);
    const pool = text(raw.pool);
    if (!seasonSlug || !FFHB_LEVELS.includes(level) || !competition || !competitionId || !pool) {
      return null;
    }
    // Les identifiants externes sont requis pour synchroniser (page équipe, iCal).
    if (!FFHB_EXT_ID.test(text(raw.extTeamId)) || !FFHB_EXT_ID.test(text(raw.extStructureId))) {
      return null;
    }
    return { seasonSlug, level: level as FfhbLevel, competition, competitionId, pool };
  },
  fetchSyncData: ({ ref, raw, cache, previousVenues }) =>
    fetchFfhbSyncData({
      ref,
      extTeamId: text(raw.extTeamId),
      extStructureId: text(raw.extStructureId),
      cache,
      previousVenues,
    }),
};

/** Identifiant numérique FFR (phase / poule) : uniquement des chiffres. */
const FFR_NUMERIC_ID = /^\d+$/;

/** Segment de chemin FFR (ligue, compétition, phase) : minuscules, chiffres, tirets. */
const FFR_SLUG = /^[a-z0-9-]+$/;

/** Vrai si le segment est un slug FFR sûr (jamais un préfixe `match…`). */
function isSafeFfrSlug(value: string): boolean {
  return FFR_SLUG.test(value) && !value.startsWith("match");
}

const FFR_LEVELS: readonly FfrLevel[] = ["regionales", "nationales"];

const ffr: FederationProvider<FfrPoolRef> = {
  id: "ffr",
  label: "FFR",
  sportKeys: ["rugby"],
  parseUrl: parseFfrUrl,
  canonicalUrl: ffrPoolUrl,
  fetchPool: (ref, cache) => fetchFfrPoolCached(cache, ref),
  linkFields: (ref) => ({
    level: ref.level,
    league: ref.league,
    competition: ref.competition,
    phaseSlug: ref.phaseSlug,
    phaseId: ref.phaseId,
    pool: ref.pool,
  }),
  readRef(raw) {
    const level = text(raw.level);
    if (!(FFR_LEVELS as readonly string[]).includes(level)) return null;
    const league = raw.league === null ? null : text(raw.league) || null;
    if (level === "regionales" && league === null) return null;
    if (level === "nationales" && league !== null) return null;
    if (league !== null && !isSafeFfrSlug(league)) return null;
    const competition = text(raw.competition);
    const phaseSlug = text(raw.phaseSlug);
    const phaseId = text(raw.phaseId);
    if (
      !isSafeFfrSlug(competition) ||
      !isSafeFfrSlug(phaseSlug) ||
      !FFR_NUMERIC_ID.test(phaseId)
    ) {
      return null;
    }
    let pool: string | null;
    if (raw.pool === null) {
      pool = null;
    } else {
      const poolId = text(raw.pool);
      if (!FFR_NUMERIC_ID.test(poolId)) return null;
      pool = poolId;
    }
    return {
      level: level as FfrLevel,
      league,
      competition,
      phaseSlug,
      phaseId,
      pool,
    };
  },
  fetchSyncData: ({ ref, cache }) => fetchFfrSyncData({ ref, cache }),
};

// Le registre ne manipule que l'interface commune ; les références sont opaques.
const PROVIDERS = [ffvb, ffhb, ffr] as unknown as FederationProvider<unknown>[];

/** Fournisseur dont le lien [raw] est valide, avec sa référence ; `null` sinon. */
export function providerForUrl(
  raw: unknown,
): { provider: FederationProvider<unknown>; ref: unknown } | null {
  for (const provider of PROVIDERS) {
    const ref = provider.parseUrl(raw);
    if (ref) return { provider, ref };
  }
  return null;
}

/** Fournisseur d'identifiant [id], `null` si inconnu. */
export function providerById(id: unknown): FederationProvider<unknown> | null {
  return PROVIDERS.find((provider) => provider.id === id) ?? null;
}

/** Normalise un sport comme `lib/utils/sport_emoji.dart` (minuscules, sans accents ni tirets). */
function normalizeSport(sport: string): string {
  return sport
    .toLowerCase()
    .trim()
    .normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "")
    .replace(/-/g, "");
}

/** Vrai si le sport du club (non renseigné = accepté) correspond au fournisseur. */
export function providerMatchesSport(
  provider: FederationProvider<unknown>,
  sport: unknown,
): boolean {
  const key = typeof sport === "string" ? normalizeSport(sport) : "";
  if (key === "") return true;
  return provider.sportKeys.some((sportKey) => key.includes(sportKey));
}

/**
 * Vrai si le lien écrit pour [team] serait relisible par la synchro
 * (`readRef` sur les champs de liaison) : refuse par ex. une équipe FFHandball
 * dont les identifiants externes n'ont pas pu être lus.
 */
export function isLinkComplete(
  provider: FederationProvider<unknown>,
  ref: unknown,
  team: PoolTeam,
): boolean {
  return provider.readRef({ ...provider.linkFields(ref, team) }) !== null;
}

/**
 * Message de refus si la poule du [provider] ne correspond pas au sport du
 * club ([clubSport], chaîne libre), `null` si le lien est acceptable.
 */
export function federationLinkError(
  provider: FederationProvider<unknown>,
  clubSport: unknown,
): string | null {
  if (providerMatchesSport(provider, clubSport)) return null;
  const sport = typeof clubSport === "string" ? clubSport.trim() : "";
  return `Ce lien est une poule ${provider.label}, mais ton club est en ${sport}`;
}
