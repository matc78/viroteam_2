import {
  FederationFetchError,
  FFVB_FETCH_TIMEOUT_MS,
  FFVB_USER_AGENT,
  type PoolCache,
} from "./ffvbFetch";
import {
  parseFfhbIcsVenues,
  parseFfhbPoolPage,
  parseFfhbTeamMatches,
  readSmartfireComponent,
} from "./ffhbParser";
import {
  ffhbIcsUrl,
  ffhbPoolKey,
  ffhbPoolUrl,
  ffhbTeamUrl,
  type FfhbPoolRef,
} from "./ffhbUrl";
import type { PoolData } from "./federationTypes";

/** Lit une URL FFHandball en UTF-8 (mêmes délai et User-Agent que FFVB). */
async function fetchUtf8(url: string): Promise<string> {
  const response = await fetch(url, {
    headers: { "User-Agent": FFVB_USER_AGENT },
    redirect: "error",
    signal: AbortSignal.timeout(FFVB_FETCH_TIMEOUT_MS),
  });
  if (!response.ok) {
    throw new FederationFetchError(`FFHandball HTTP ${response.status}`);
  }
  return new TextDecoder("utf-8").decode(await response.arrayBuffer());
}

/**
 * Lit classement et équipes d'une poule FFHandball (sans matchs).
 * Lève [FederationFetchError] si la page n'a aucun composant de classement,
 * ni classement ni équipes.
 */
export async function fetchFfhbPool(ref: FfhbPoolRef): Promise<PoolData> {
  const html = await fetchUtf8(ffhbPoolUrl(ref));
  // Page 200 sans aucun composant de classement : structure du site changée, pas une poule vide.
  if (
    readSmartfireComponent(html, "competitions---mini-classement-or-ads") === null &&
    readSmartfireComponent(html, "competitions---classement") === null
  ) {
    throw new FederationFetchError(`Classement FFHandball introuvable (${ffhbPoolKey(ref)})`);
  }
  const page = parseFfhbPoolPage(html);
  if (page.standings.length === 0 && page.teams.length === 0) {
    throw new FederationFetchError(`Poule FFHandball vide ou illisible (${ffhbPoolKey(ref)})`);
  }
  return { poolLabel: page.poolLabel, standings: page.standings, matches: [], teams: page.teams };
}

/** Lit une poule FFHandball via [cache] (une seule requête par poule et par exécution). */
export function fetchFfhbPoolCached(cache: PoolCache, ref: FfhbPoolRef): Promise<PoolData> {
  const key = ffhbPoolKey(ref);
  let pending = cache.get(key);
  if (!pending) {
    pending = fetchFfhbPool(ref);
    cache.set(key, pending);
  }
  return pending;
}

/**
 * Données de synchro d'une équipe : classement de la poule, matchs de la page
 * équipe, salles issues de l'iCal. Une salle absente de l'iCal (ou un iCal en
 * erreur) garde la valeur de [previousVenues].
 */
export async function fetchFfhbSyncData(params: {
  ref: FfhbPoolRef;
  extTeamId: string;
  extStructureId: string;
  cache: PoolCache;
  previousVenues: Map<string, string | null>;
}): Promise<PoolData> {
  const pool = await fetchFfhbPoolCached(params.cache, params.ref);
  const teams = pool.teams ?? [];
  const teamHtml = await fetchUtf8(ffhbTeamUrl(params.ref, params.extTeamId));
  // Composant absent = page inattendue : on ne doit pas la prendre pour « aucun match ».
  if (readSmartfireComponent(teamHtml, "competitions---rencontre-list") === null) {
    throw new FederationFetchError(
      `Matchs FFHandball introuvables (${ffhbPoolKey(params.ref)}, équipe ${params.extTeamId})`,
    );
  }
  const matches = parseFfhbTeamMatches(teamHtml, teams, params.ref.pool);

  let icsVenues = new Map<string, string>();
  try {
    icsVenues = parseFfhbIcsVenues(await fetchUtf8(ffhbIcsUrl(params.ref, params.extStructureId)));
  } catch (error) {
    console.warn("[federation] iCal FFHandball illisible, salles précédentes conservées", {
      pool: ffhbPoolKey(params.ref),
      error: error instanceof Error ? error.message : String(error),
    });
  }

  return {
    ...pool,
    matches: matches.map((match) => ({
      ...match,
      venue: icsVenues.get(match.code) ?? params.previousVenues.get(match.code) ?? match.venue,
    })),
  };
}
