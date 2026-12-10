import type {
  MatchOutcome,
  PoolMatch,
  PoolStandingRow,
  PoolTeam,
} from "./federationTypes";
import { poolTeamKey } from "./ffvbParser";

/** Page de poule FFHandball : intitulé, classement et équipes de la poule. */
export type FfhbPoolPage = {
  poolLabel: string;
  standings: PoolStandingRow[];
  teams: PoolTeam[];
};

type Json = Record<string, unknown>;

/** Décode les entités HTML utilisées dans les attributs des composants. */
function decodeEntities(text: string): string {
  return text
    .replace(/&quot;/g, '"')
    .replace(/&#039;/g, "'")
    .replace(/&lt;/g, "<")
    .replace(/&gt;/g, ">")
    .replace(/&amp;/g, "&");
}

/** Échappe un nom pour l'inclure dans une expression régulière. */
function escapeRegExp(text: string): string {
  return text.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
}

/**
 * Lit les attributs JSON d'un composant `<smartfire-component name='…' attributes="…">`.
 * Renvoie `null` si le composant est absent ou si son JSON est illisible.
 */
export function readSmartfireComponent(html: string, name: string): Record<string, unknown> | null {
  const re = new RegExp(
    `<smartfire-component\\s+name='${escapeRegExp(name)}'\\s+attributes="([^"]*)"`,
  );
  const match = re.exec(html);
  if (!match) return null;
  try {
    const parsed: unknown = JSON.parse(decodeEntities(match[1]));
    return parsed && typeof parsed === "object" && !Array.isArray(parsed) ? (parsed as Json) : null;
  } catch {
    return null;
  }
}

/** Convertit une valeur du site (nombre ou chaîne) en nombre, 0 par défaut. */
function toNumber(value: unknown): number {
  const n = typeof value === "number" ? value : Number.parseInt(String(value ?? ""), 10);
  return Number.isFinite(n) ? n : 0;
}

/** Valeur texte d'un champ, `""` si absent. */
function toText(value: unknown): string {
  return value === null || value === undefined ? "" : String(value);
}

/** Tableau d'objets d'un champ, `[]` si absent. */
function toRecords(value: unknown): Json[] {
  return Array.isArray(value) ? (value.filter((v) => v && typeof v === "object") as Json[]) : [];
}

/** Convertit `"-1;1;0"` (du plus ancien au plus récent) en issues de match. */
function parseRecentResults(value: unknown): MatchOutcome[] {
  const outcomes: MatchOutcome[] = [];
  for (const part of toText(value).split(";")) {
    if (part.trim() === "1") outcomes.push("win");
    else if (part.trim() === "0") outcomes.push("draw");
    else if (part.trim() === "-1") outcomes.push("loss");
  }
  return outcomes;
}

/** Construit une ligne de classement (champs volley à 0). */
function standingRow(raw: Json): PoolStandingRow {
  const name = toText(raw.equipe_libelle);
  return {
    key: poolTeamKey(name),
    rank: toNumber(raw.place),
    name,
    points: toNumber(raw.point),
    played: toNumber(raw.joue),
    won: toNumber(raw.gagne),
    lost: toNumber(raw.perdu),
    forfeits: 0,
    wins30: 0,
    wins31: 0,
    wins32: 0,
    losses23: 0,
    losses13: 0,
    losses03: 0,
    setsFor: 0,
    setsAgainst: 0,
    pointsFor: 0,
    pointsAgainst: 0,
    drawn: toNumber(raw.nul),
    scoreFor: toNumber(raw.butPlus),
    scoreAgainst: toNumber(raw.butMoins),
    recentResults: parseRecentResults(raw.dernieresRencontres),
    bonusOffensive: 0,
    bonusDefensive: 0,
  };
}

/**
 * Lit une page de poule FFHandball : intitulé « COMPÉTITION · POULE », classement
 * et équipes de la poule (ordonnées par rang puis par nom).
 */
export function parseFfhbPoolPage(html: string): FfhbPoolPage {
  const header = readSmartfireComponent(html, "page-header");
  const selector = readSmartfireComponent(html, "competitions---poule-selector");
  const selectedPool = (selector?.selected_poule ?? null) as Json | null;
  const title = toText(header?.title);
  const poolName = toText(selectedPool?.libelle);
  const poolLabel = [title, poolName].filter((part) => part !== "").join(" · ");

  const rawStandings = toRecords(
    (readSmartfireComponent(html, "competitions---mini-classement-or-ads") ?? {}).classements,
  );
  const fallback = toRecords((readSmartfireComponent(html, "competitions---classement") ?? {}).classements);
  const classements = rawStandings.length > 0 ? rawStandings : fallback;
  const standings = classements.map(standingRow);

  const rankByTeamId = new Map<string, number>();
  for (const raw of classements) rankByTeamId.set(toText(raw.equipeId), toNumber(raw.place));

  const poolId = toText(selectedPool?.id);
  // Sans poule sélectionnée on ne sait pas quelles équipes garder : aucune.
  const rawTeams =
    poolId === ""
      ? []
      : toRecords((readSmartfireComponent(html, "competitions---calendar-button") ?? {}).equipes).filter(
          (team) => toText(team.pouleId) === poolId,
        );
  const sorted = rawTeams
    .map((team) => ({ team, rank: rankByTeamId.get(toText(team.id)) ?? Number.MAX_SAFE_INTEGER }))
    .sort((a, b) => a.rank - b.rank || toText(a.team.libelle).localeCompare(toText(b.team.libelle)));
  const teams: PoolTeam[] = sorted.map(({ team }) => {
    const name = toText(team.libelle);
    return {
      key: poolTeamKey(name),
      name,
      externalIds: {
        equipeId: toText(team.id),
        extEquipeId: toText(team.ext_equipeId),
        extStructureId: toText(team.ext_structureId),
      },
    };
  });

  return { poolLabel, standings, teams };
}

/**
 * Convertit la date d'une rencontre en date et heure locales Europe/Paris.
 * Une date avec décalage (`Z`, `+02:00`) est convertie ; une date sans
 * décalage est déjà locale et lue telle quelle. `null` si illisible.
 */
export function toParisDateTime(value: unknown): { date: string; time: string } | null {
  if (typeof value !== "string" || value.length < 16) return null;
  if (/(Z|[+-]\d{2}:?\d{2})$/.test(value)) {
    const instant = new Date(value);
    if (Number.isNaN(instant.getTime())) return null;
    const parts = new Intl.DateTimeFormat("en-CA", {
      timeZone: "Europe/Paris",
      year: "numeric",
      month: "2-digit",
      day: "2-digit",
      hour: "2-digit",
      minute: "2-digit",
      hourCycle: "h23",
    }).formatToParts(instant);
    const get = (type: string) => parts.find((part) => part.type === type)?.value ?? "00";
    return {
      date: `${get("year")}-${get("month")}-${get("day")}`,
      time: `${get("hour")}:${get("minute")}`,
    };
  }
  return { date: value.slice(0, 10), time: value.slice(11, 16) };
}

/**
 * Lit les matchs d'une page équipe FFHandball. Les noms viennent de `teams`
 * (par `equipeId`), avec repli sur le libellé de la rencontre. `venue` reste `null`.
 * Les rencontres sans identifiant, ou d'une autre poule que [poolId] (quand les
 * deux sont connus), sont ignorées ; les dates sont converties en Europe/Paris.
 */
export function parseFfhbTeamMatches(
  html: string,
  teams: PoolTeam[],
  poolId?: string,
): PoolMatch[] {
  const rencontres = toRecords(
    (readSmartfireComponent(html, "competitions---rencontre-list") ?? {}).rencontres,
  ).filter((raw) => {
    // Sans identifiant de rencontre, pas de code stable : on l'ignore.
    if (toText(raw.ext_rencontreId) === "") return false;
    // La page équipe liste aussi d'autres poules : on garde celle du lien.
    const rencontrePool = toText(raw.extPouleId);
    return !poolId || rencontrePool === "" || rencontrePool === poolId;
  });
  const byId = new Map<string, PoolTeam>();
  for (const team of teams) {
    const id = team.externalIds?.equipeId;
    if (id) byId.set(id, team);
  }
  const side = (raw: Json, n: 1 | 2): { key: string; name: string } => {
    const known = byId.get(toText(raw[`equipe${n}Id`]));
    if (known) return { key: known.key, name: known.name };
    const name = toText(raw[`equipe${n}Libelle`]);
    return { key: poolTeamKey(name), name };
  };

  return rencontres.map((raw) => {
    const when = toParisDateTime(raw.date);
    const home = side(raw, 1);
    const away = side(raw, 2);
    const hasScore = raw.equipe1Score !== null && raw.equipe1Score !== undefined
      && raw.equipe2Score !== null && raw.equipe2Score !== undefined;
    return {
      code: toText(raw.ext_rencontreId),
      round: toNumber(raw.journeeNumero),
      date: when?.date ?? null,
      time: when?.time ?? null,
      homeKey: home.key,
      homeName: home.name,
      awayKey: away.key,
      awayName: away.name,
      venue: null,
      score: hasScore
        ? { home: toNumber(raw.equipe1Score), away: toNumber(raw.equipe2Score), sets: [] }
        : null,
    };
  });
}

/**
 * Lit un fichier iCal d'équipe et associe chaque `ext_rencontreId` à sa salle
 * (`LOCATION`, sans les `\,` d'échappement).
 */
export function parseFfhbIcsVenues(ics: string): Map<string, string> {
  const unfolded = ics.replace(/\r?\n[ \t]/g, "");
  const venues = new Map<string, string>();
  for (const event of unfolded.split("BEGIN:VEVENT").slice(1)) {
    const id = /^URL:.*rencontre-(\d+)/m.exec(event)?.[1];
    const location = /^LOCATION:(.*)$/m.exec(event)?.[1];
    if (id && location) venues.set(id, location.replace(/\\,/g, ",").trim());
  }
  return venues;
}
