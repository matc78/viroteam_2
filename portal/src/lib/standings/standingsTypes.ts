/**
 * Modèle du classement fédéral côté portail : lecture des documents
 * `teams/{teamId}.federation` et `teams/{teamId}/federation/{standings|matches}`
 * écrits par la synchro (Functions). Miroir de `lib/models/team_federation.dart`.
 */

/** Fournisseur de données fédérales synchronisable pour un club. */
export type FederationProviderId = "ffvb" | "ffhb" | "ffr";

/** Résultat d’un match du point de vue d’une équipe (forme récente). */
export type MatchOutcome = "win" | "draw" | "loss";

/** Description d’un fournisseur fédéral. Miroir de `FederationProvider` (app). */
export type FederationProviderInfo = {
  /** Nom affiché à l’utilisateur. */
  label: string;
  /** Les matchs se jouent en sets (volley). */
  hasSets: boolean;
  /** Un match nul est possible (hand, rugby). */
  allowsDraws: boolean;
  /** Classement avec bonus offensifs / défensifs (rugby). */
  hasBonusPoints: boolean;
  /** La synchro importe les lieux des matchs. */
  providesVenues: boolean;
  /** La synchro importe tout le calendrier de la poule (volley, rugby). */
  hasFullPoolCalendar: boolean;
  /** Libellé de la colonne score (Sets / Buts / Points marqués). */
  scoreLabel: string;
  /** Contrôle local rapide d’un lien collé ; le serveur revalide. */
  looksLikePoolLink(value: string): boolean;
};

const FFHB_PATH =
  /^\/competitions\/saison-\d{4}-\d{4}-\d+\/(departemental|regional|national)\/[a-z0-9-]+-\d+\/poule-\d+(\/(journee-\d+|classements))?\/?$/;

/** Même chemin que `FFR_PATH` côté Functions (`ffrUrl.ts`) et app Flutter ; pas de préfixe `match`. */
const FFR_PATH =
  /^\/(?:regionales\/((?!match)[a-z0-9-]+)|nationales)\/((?!match)[a-z0-9-]+)\/((?!match)[a-z0-9-]+?)-(\d+)(?:\/(\d+))?(?:\/(?:classements|calendrier-resultats))?\/?$/;

/** Hôte et chemin d’un lien, `null` s’il n’est pas une URL. */
function hostAndPath(value: string): { host: string; path: string } | null {
  try {
    const url = new URL(value.trim());
    return { host: url.hostname.toLowerCase(), path: url.pathname };
  } catch {
    return null;
  }
}

/** Fournisseurs fédéraux connus, par identifiant (`teams.federation.provider`). */
export const FEDERATION_PROVIDERS: Record<FederationProviderId, FederationProviderInfo> = {
  ffvb: {
    label: "FFVB",
    hasSets: true,
    allowsDraws: false,
    hasBonusPoints: false,
    providesVenues: true,
    hasFullPoolCalendar: true,
    scoreLabel: "Sets",
    looksLikePoolLink(value) {
      const link = hostAndPath(value);
      return (
        link !== null &&
        link.host.endsWith("ffvbbeach.org") &&
        link.path.endsWith("vbspo_calendrier.php")
      );
    },
  },
  ffhb: {
    label: "FFHandball",
    hasSets: false,
    allowsDraws: true,
    hasBonusPoints: false,
    providesVenues: true,
    hasFullPoolCalendar: false,
    scoreLabel: "Buts",
    looksLikePoolLink(value) {
      const link = hostAndPath(value);
      return (
        link !== null &&
        (link.host === "www.ffhandball.fr" || link.host === "ffhandball.fr") &&
        FFHB_PATH.test(link.path)
      );
    },
  },
  ffr: {
    label: "FFR",
    hasSets: false,
    allowsDraws: true,
    hasBonusPoints: true,
    providesVenues: false,
    hasFullPoolCalendar: true,
    scoreLabel: "Points marqués",
    looksLikePoolLink(value) {
      const link = hostAndPath(value);
      return (
        link !== null &&
        link.host === "monclubhouse.ffr.fr" &&
        FFR_PATH.test(link.path)
      );
    },
  },
};

/** Clé de sport normalisée : minuscules, sans accents, tirets ni espaces. */
function normalizeSportKey(sport: string | null | undefined): string {
  return (sport ?? "")
    .normalize("NFD")
    .replace(/[̀-ͯ]/g, "")
    .toLowerCase()
    .replace(/[^a-z0-9]/g, "");
}

/** Fournisseur synchronisable pour le sport du club, `null` sinon. */
export function federationProviderForSport(
  sport: string | null | undefined,
): FederationProviderId | null {
  const key = normalizeSportKey(sport);
  if (key.includes("volley")) return "ffvb";
  if (key.includes("handball")) return "ffhb";
  if (key.includes("rugby")) return "ffr";
  return null;
}

/** Fournisseur d’un lien stocké (`federation.provider`), `null` si inconnu. */
export function federationProviderFromId(
  id: string | null | undefined,
): FederationProviderId | null {
  return id === "ffvb" || id === "ffhb" || id === "ffr" ? id : null;
}

/**
 * `true` si le match vient d’un fournisseur sans lieux et qu’aucun lieu
 * n’est encore saisi (ex. FFR). Miroir de `PlanningEventDisplay.needsVenueNotice`.
 */
export function needsVenueNotice(event: {
  source?: string | null;
  location?: string | null;
}): boolean {
  const provider = federationProviderFromId(event.source);
  if (provider === null || FEDERATION_PROVIDERS[provider].providesVenues) {
    return false;
  }
  const location = event.location?.trim();
  return location === undefined || location.length === 0;
}

/** Lien d’une équipe vers sa poule fédérale (`teams/{id}.federation`). */
export type TeamFederationLink = {
  provider: string;
  /** Clé de l’équipe du club dans la poule (`usm-de-viroflay`). */
  teamKey: string;
  /** Nom publié par la fédération. */
  teamName: string;
  url: string | null;
  season: string | null;
  pool: string | null;
  poolLabel: string | null;
  lastSyncAt: Date | null;
  lastSyncFailed: boolean;
  /** Joueurs non convoqués par défaut sur les matchs importés. */
  excludedMemberIds: string[];
};

/** Équipe du club liée à une poule. */
export type FederationTeam = {
  id: string;
  clubId: string;
  name: string;
  category: string;
  playerIds: string[];
  coachIds: string[];
  federation: TeamFederationLink;
};

/** Ligne du classement d’une poule. */
export type PoolStandingRow = {
  key: string;
  rank: number;
  name: string;
  points: number;
  played: number;
  won: number;
  lost: number;
  /** Matchs nuls (hand ; 0 en volley). */
  drawn: number;
  forfeits: number;
  wins30: number;
  wins31: number;
  wins32: number;
  losses23: number;
  losses13: number;
  losses03: number;
  setsFor: number;
  setsAgainst: number;
  pointsFor: number;
  pointsAgainst: number;
  /** Buts / points de marque (hand, rugby ; 0 en volley). */
  scoreFor: number;
  scoreAgainst: number;
  /** Bonus offensifs (rugby ; 0 sinon). */
  bonusOffensive: number;
  /** Bonus défensifs (rugby ; 0 sinon). */
  bonusDefensive: number;
  /** Forme récente, du plus ancien au plus récent (hand, rugby ; vide en volley). */
  recentResults: MatchOutcome[];
  /** Rang avant les matchs de la semaine (figé par la synchro), `null` si inconnu. */
  previousRank: number | null;
};

/**
 * Places gagnées (> 0) ou perdues (< 0) depuis la semaine précédente,
 * `null` si le rang de référence est inconnu.
 */
export function rankMovement(row: PoolStandingRow): number | null {
  if (row.previousRank == null || row.previousRank <= 0 || row.rank <= 0) {
    return null;
  }
  return row.previousRank - row.rank;
}

/**
 * Vrai si au moins une équipe a un rang de référence : la colonne
 * d’évolution de la semaine s’affiche alors pour toutes les lignes
 * (`PoolStandings.hasRankMovement` côté app).
 */
export function hasRankMovement(rows: PoolStandingRow[]): boolean {
  return rows.some((row) => rankMovement(row) != null);
}

/**
 * Évolution du rang sur la semaine pour le lecteur d’écran (mêmes textes
 * que `AppCopy.standings.rankMovementLabel` côté app).
 */
export function rankMovementLabel(movement: number): string {
  if (movement === 0) return "stable cette semaine";
  const places = Math.abs(movement);
  const unit = places > 1 ? "places" : "place";
  return movement > 0
    ? `gagne ${places} ${unit} cette semaine`
    : `perd ${places} ${unit} cette semaine`;
}

/** Infobulle courte de l’évolution du rang (« +2 », « -1 », « = »). */
export function rankMovementHint(movement: number): string {
  if (movement === 0) return "= cette semaine";
  return `${movement > 0 ? "+" : "-"}${Math.abs(movement)} cette semaine`;
}

/** Classement d’une poule (`federation/standings`). */
export type PoolStandings = {
  rows: PoolStandingRow[];
  /** Clé de l’équipe du club dans la poule. */
  myTeamKey: string;
  poolLabel: string | null;
  fetchedAt: Date | null;
};

/** Score publié d’un match (recevant / visiteur). */
export type PoolMatchScore = {
  home: number;
  away: number;
  /** Sets « recevant-visiteur » (`25-18`). */
  sets: string[];
  forfeitByHome: boolean;
  forfeitByAway: boolean;
  /** Match nul (hand) : scores égaux hors forfait. */
  isDraw: boolean;
};

/** Match de la poule (`federation/matches`). */
export type PoolMatch = {
  code: string;
  round: number;
  /** Jour `YYYY-MM-DD`, `null` si non programmé. */
  date: string | null;
  /** `HH:mm`, `null` si non programmé. */
  time: string | null;
  homeKey: string;
  homeName: string;
  awayKey: string;
  awayName: string;
  venue: string | null;
  score: PoolMatchScore | null;
};

/** Données d’une poule lues pour une équipe. */
export type PoolData = {
  standings: PoolStandings | null;
  matches: PoolMatch[];
};

type Raw = Record<string, unknown>;

function asRecord(value: unknown): Raw | null {
  return value && typeof value === "object" && !Array.isArray(value)
    ? (value as Raw)
    : null;
}

function str(value: unknown): string | null {
  return typeof value === "string" && value.trim() ? value.trim() : null;
}

function int(value: unknown): number {
  return typeof value === "number" && Number.isFinite(value)
    ? Math.trunc(value)
    : 0;
}

function strings(value: unknown): string[] {
  return Array.isArray(value)
    ? value.filter((item): item is string => typeof item === "string")
    : [];
}

function outcomes(value: unknown): MatchOutcome[] {
  return Array.isArray(value)
    ? value.filter(
        (item): item is MatchOutcome =>
          item === "win" || item === "draw" || item === "loss",
      )
    : [];
}

function toDate(value: unknown): Date | null {
  if (value instanceof Date) return value;
  const withToDate = value as { toDate?: () => Date } | null;
  if (withToDate && typeof withToDate.toDate === "function") {
    return withToDate.toDate();
  }
  return null;
}

/** Lit `teams/{id}.federation` ; `null` si absent ou incomplet. */
export function parseFederationLink(raw: unknown): TeamFederationLink | null {
  const data = asRecord(raw);
  if (!data) return null;
  const provider = str(data.provider);
  const teamKey = str(data.teamKey);
  if (!provider || !teamKey) return null;
  return {
    provider,
    teamKey,
    teamName: str(data.teamName) ?? teamKey,
    url: str(data.url),
    season: str(data.season),
    pool: str(data.pool),
    poolLabel: str(data.poolLabel),
    lastSyncAt: toDate(data.lastSyncAt),
    lastSyncFailed: data.lastSyncStatus === "error",
    excludedMemberIds: strings(data.excludedMemberIds),
  };
}

/**
 * Identifiant de la poule : l’URL canonique écrite par les Functions, sinon
 * `fournisseur|saison|poule`. Deux équipes d’un club dans la même poule
 * partagent cette clé (même règle que `TeamFederationLink.poolKey`).
 */
export function poolKeyOf(link: TeamFederationLink): string {
  return link.url ?? `${link.provider}|${link.season ?? ""}|${link.pool ?? link.teamKey}`;
}

/** Lit le document `standings` ; `null` s’il n’existe pas. */
export function parsePoolStandings(raw: unknown): PoolStandings | null {
  const data = asRecord(raw);
  if (!data) return null;
  const rows = (Array.isArray(data.rows) ? data.rows : [])
    .map(asRecord)
    .filter((row): row is Raw => row !== null)
    .map(
      (row): PoolStandingRow => ({
        key: str(row.key) ?? "",
        rank: int(row.rank),
        name: str(row.name) ?? "",
        points: int(row.points),
        played: int(row.played),
        won: int(row.won),
        lost: int(row.lost),
        drawn: int(row.drawn),
        forfeits: int(row.forfeits),
        wins30: int(row.wins30),
        wins31: int(row.wins31),
        wins32: int(row.wins32),
        losses23: int(row.losses23),
        losses13: int(row.losses13),
        losses03: int(row.losses03),
        setsFor: int(row.setsFor),
        setsAgainst: int(row.setsAgainst),
        pointsFor: int(row.pointsFor),
        pointsAgainst: int(row.pointsAgainst),
        scoreFor: int(row.scoreFor),
        scoreAgainst: int(row.scoreAgainst),
        bonusOffensive: int(row.bonusOffensive),
        bonusDefensive: int(row.bonusDefensive),
        recentResults: outcomes(row.recentResults),
        previousRank:
          typeof row.previousRank === "number" ? row.previousRank : null,
      }),
    )
    .filter((row) => row.key)
    .sort((a, b) => a.rank - b.rank);
  return {
    rows,
    myTeamKey: str(data.teamKey) ?? "",
    poolLabel: str(data.poolLabel),
    fetchedAt: toDate(data.fetchedAt),
  };
}

function parseScore(raw: unknown): PoolMatchScore | null {
  const data = asRecord(raw);
  if (!data) return null;
  if (typeof data.home !== "number" || typeof data.away !== "number") {
    return null;
  }
  const home = Math.trunc(data.home);
  const away = Math.trunc(data.away);
  const forfeit = data.forfeit === "home" || data.forfeit === "away";
  return {
    home,
    away,
    sets: strings(data.sets),
    forfeitByHome: data.forfeit === "home",
    forfeitByAway: data.forfeit === "away",
    isDraw: home === away && !forfeit,
  };
}

/** Lit la liste `matches` du document `matches` (vide si absent). */
export function parsePoolMatches(raw: unknown): PoolMatch[] {
  const data = asRecord(raw);
  const list = data && Array.isArray(data.matches) ? data.matches : [];
  return list
    .map(asRecord)
    .filter((match): match is Raw => match !== null)
    .map((match): PoolMatch => {
      const dateIso = str(match.date);
      return {
        code: str(match.code) ?? "",
        round: int(match.round),
        date: dateIso ? dateIso.slice(0, 10) : null,
        time: str(match.time),
        homeKey: str(match.homeKey) ?? "",
        homeName: str(match.homeName) ?? "",
        awayKey: str(match.awayKey) ?? "",
        awayName: str(match.awayName) ?? "",
        venue: str(match.venue),
        score: parseScore(match.score),
      };
    })
    .filter((match) => match.code);
}
