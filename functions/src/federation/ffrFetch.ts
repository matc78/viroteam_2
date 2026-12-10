import {
  FederationFetchError,
  FFVB_FETCH_TIMEOUT_MS,
  FFVB_USER_AGENT,
  type PoolCache,
} from "./ffvbFetch";
import { parseFfrCalendarPage, parseFfrStandingsPage } from "./ffrParser";
import {
  ffrCalendarUrl,
  ffrPoolKey,
  ffrStandingsUrl,
  type FfrPoolRef,
} from "./ffrUrl";
import type { PoolData } from "./federationTypes";

/**
 * Garde-fou avant l'appel réseau : refuse les chemins rencontre (`match*`),
 * `/api/` et `/clubs/` (robots.txt / liens fabriqués).
 */
export function assertSafeFfrFetchUrl(url: string): void {
  let parsed: URL;
  try {
    parsed = new URL(url);
  } catch {
    throw new FederationFetchError("URL FFR invalide");
  }
  const path = parsed.pathname;
  if (path.startsWith("/api/") || path.startsWith("/clubs/")) {
    throw new FederationFetchError(`URL FFR interdite (${path})`);
  }
  for (const segment of path.split("/")) {
    if (segment.startsWith("match")) {
      throw new FederationFetchError(`URL FFR interdite (${path})`);
    }
  }
}

/** Lit une URL FFR en UTF-8 (mêmes délai et User-Agent que FFVB). */
async function fetchUtf8(url: string): Promise<string> {
  assertSafeFfrFetchUrl(url);
  const response = await fetch(url, {
    headers: { "User-Agent": FFVB_USER_AGENT },
    redirect: "error",
    signal: AbortSignal.timeout(FFVB_FETCH_TIMEOUT_MS),
  });
  if (!response.ok) {
    throw new FederationFetchError(`FFR HTTP ${response.status}`);
  }
  return new TextDecoder("utf-8").decode(await response.arrayBuffer());
}

/**
 * Lit classement et équipes d'une poule FFR (sans matchs).
 * Lève [FederationFetchError] si `rankingData` est absent de la page.
 */
export async function fetchFfrPool(ref: FfrPoolRef): Promise<PoolData> {
  const html = await fetchUtf8(ffrStandingsUrl(ref));
  const page = parseFfrStandingsPage(html);
  // Page 200 sans rankingData : structure du site changée, pas une poule vide.
  if (!page) {
    throw new FederationFetchError(`Classement FFR introuvable (${ffrPoolKey(ref)})`);
  }
  return {
    poolLabel: page.poolLabel,
    standings: page.standings,
    matches: [],
    teams: page.teams,
  };
}

/** Lit une poule FFR via [cache] (une seule requête par poule et par exécution). */
export function fetchFfrPoolCached(cache: PoolCache, ref: FfrPoolRef): Promise<PoolData> {
  const key = ffrPoolKey(ref);
  let pending = cache.get(key);
  if (!pending) {
    pending = fetchFfrPool(ref);
    cache.set(key, pending);
  }
  return pending;
}

/**
 * Données de synchro d'une poule FFR : classement via le cache et matchs du
 * calendrier-résultats (`venue` toujours `null`).
 */
export async function fetchFfrSyncData(params: {
  ref: FfrPoolRef;
  cache: PoolCache;
}): Promise<PoolData> {
  const pool = await fetchFfrPoolCached(params.cache, params.ref);
  const calendarHtml = await fetchUtf8(ffrCalendarUrl(params.ref));
  const matches = parseFfrCalendarPage(calendarHtml);
  // Calendrier 200 sans calendarResultsData : page inattendue, pas « aucun match ».
  if (!matches) {
    throw new FederationFetchError(
      `Calendrier FFR introuvable (${ffrPoolKey(params.ref)})`,
    );
  }
  return { ...pool, matches };
}
