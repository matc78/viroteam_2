/**
 * Lecture des pages FFR (classement / calendrier) : extraction du flux RSC
 * Next.js puis mapping vers les types communs de fédération.
 */

import type {
  MatchOutcome,
  PoolMatch,
  PoolStandingRow,
  PoolTeam,
} from "./federationTypes";
import { toParisDateTime } from "./ffhbParser";

type Json = Record<string, unknown>;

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

/**
 * Concatène les chaînes des `self.__next_f.push([1,"…"])` du HTML, chacune
 * décodée via `JSON.parse` de son littéral. Parcours caractère par caractère
 * (pas de regex sur le fichier entier).
 */
export function readFfrFlight(html: string): string {
  const marker = "self.__next_f.push([1,";
  const parts: string[] = [];
  let from = 0;
  while (from < html.length) {
    const start = html.indexOf(marker, from);
    if (start < 0) break;
    let i = start + marker.length;
    while (i < html.length && (html[i] === " " || html[i] === "\n" || html[i] === "\r" || html[i] === "\t")) {
      i += 1;
    }
    const quote = html[i];
    if (quote !== '"' && quote !== "'") {
      from = start + marker.length;
      continue;
    }
    i += 1;
    let literal = quote;
    let escaped = false;
    for (; i < html.length; i++) {
      const ch = html[i];
      literal += ch;
      if (escaped) {
        escaped = false;
        continue;
      }
      if (ch === "\\") {
        escaped = true;
        continue;
      }
      if (ch === quote) break;
    }
    try {
      const decoded: unknown = JSON.parse(literal);
      if (typeof decoded === "string") parts.push(decoded);
    } catch {
      // Chunk illisible : on ignore et on continue.
    }
    from = i + 1;
  }
  return parts.join("");
}

/**
 * Lit la valeur JSON (tableau ou objet) qui suit `"key":` dans [flight], en
 * respectant les chaînes et les parenthèses équilibrées. Si une occurrence
 * n'est pas un objet ou un tableau (ex. référence RSC), passe à la suivante.
 * `null` si aucune valeur lisible.
 */
export function readFfrJson(flight: string, key: string): unknown | null {
  const needle = `"${key}":`;
  let from = 0;
  while (from < flight.length) {
    const at = flight.indexOf(needle, from);
    if (at < 0) return null;
    let i = at + needle.length;
    while (
      i < flight.length &&
      (flight[i] === " " || flight[i] === "\n" || flight[i] === "\r" || flight[i] === "\t")
    ) {
      i += 1;
    }
    const open = flight[i];
    if (open !== "{" && open !== "[") {
      from = at + needle.length;
      continue;
    }
    const close = open === "{" ? "}" : "]";
    let depth = 0;
    let inString = false;
    let escaped = false;
    const start = i;
    for (; i < flight.length; i++) {
      const ch = flight[i];
      if (inString) {
        if (escaped) {
          escaped = false;
          continue;
        }
        if (ch === "\\") {
          escaped = true;
          continue;
        }
        if (ch === '"') inString = false;
        continue;
      }
      if (ch === '"') {
        inString = true;
        continue;
      }
      if (ch === "{" || ch === "[") {
        depth += 1;
        continue;
      }
      if (ch === "}" || ch === "]") {
        depth -= 1;
        if (depth === 0) {
          if (ch !== close) return null;
          try {
            return JSON.parse(flight.slice(start, i + 1));
          } catch {
            return null;
          }
        }
      }
    }
    return null;
  }
  return null;
}

/** Nom d'équipe affiché : `nomEdito`, sinon `nom`. */
function teamName(raw: Json | null | undefined): string {
  if (!raw) return "";
  const edito = toText(raw.nomEdito).trim();
  if (edito !== "") return edito;
  return toText(raw.nom).trim();
}

/** Convertit `DerniersResultats` (plus récent → plus ancien) en issues chronologiques. */
function parseRecentResults(value: unknown): MatchOutcome[] {
  const outcomes: MatchOutcome[] = [];
  for (const raw of toRecords(value).slice().reverse()) {
    const type = toText(raw.type);
    if (type === "victoire") outcomes.push("win");
    else if (type === "nul") outcomes.push("draw");
    else if (type === "defaite") outcomes.push("loss");
  }
  return outcomes;
}

/** Construit une ligne de classement FFR (champs volley à 0). */
function standingRow(raw: Json): PoolStandingRow {
  const equipe = (raw.competitionEquipeId ?? null) as Json | null;
  const classement = (raw.classementId ?? null) as Json | null;
  return {
    key: toText(equipe?.id),
    rank: toNumber(raw.position),
    name: teamName(equipe),
    points: toNumber(classement?.pointTerrain),
    played: toNumber(classement?.joues),
    won: toNumber(classement?.gagnes),
    lost: toNumber(classement?.perdus),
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
    drawn: toNumber(classement?.nuls),
    scoreFor: toNumber(classement?.pointsDeMarqueAcquis),
    scoreAgainst: toNumber(classement?.pointsDeMarqueConcedes),
    recentResults: parseRecentResults(raw.DerniersResultats),
    bonusOffensive: toNumber(classement?.bonusOffensif),
    bonusDefensive: toNumber(classement?.bonusDefensif),
  };
}

/**
 * Intitulé de poule : titre de page HTML sans le préfixe « Classement » ni
 * le suffixe « Rugby ».
 */
function poolLabelFromHtml(html: string): string {
  const raw = html.match(/<title>([^<]*)<\/title>/i)?.[1] ?? "";
  const decoded = raw
    .replace(/&amp;/g, "&")
    .replace(/&quot;/g, '"')
    .replace(/&#039;/g, "'")
    .replace(/&lt;/g, "<")
    .replace(/&gt;/g, ">");
  return decoded
    .replace(/^Classement\s+/i, "")
    .replace(/\s+Rugby\s*$/i, "")
    .replace(/\s+/g, " ")
    .trim();
}

/**
 * Lit une page de classement FFR. `null` si `rankingData` est absent du flux.
 */
export function parseFfrStandingsPage(
  html: string,
): { poolLabel: string; standings: PoolStandingRow[]; teams: PoolTeam[] } | null {
  const rankingData = readFfrJson(readFfrFlight(html), "rankingData");
  if (!Array.isArray(rankingData)) return null;
  const standings = toRecords(rankingData).map(standingRow);
  const teams: PoolTeam[] = standings.map((row) => ({
    key: row.key,
    name: row.name,
    externalIds: { competitionEquipeId: row.key },
  }));
  return {
    poolLabel: poolLabelFromHtml(html),
    standings,
    teams,
  };
}

/** Score uniquement si le match est terminé et les deux résultats sont numériques. */
function matchScore(raw: Json): PoolMatch["score"] {
  // NFC des deux côtés : le flux RSC peut encoder « terminé » en forme décomposée.
  if (toText(raw.etatMixte).normalize("NFC") !== "terminé".normalize("NFC")) return null;
  const home = raw.rencontreResultatLocaleFdmd;
  const away = raw.rencontreResultatVisiteuseFdmd;
  if (typeof home !== "number" || typeof away !== "number") return null;
  if (!Number.isFinite(home) || !Number.isFinite(away)) return null;
  return { home, away, sets: [] };
}

/**
 * Lit une page calendrier-résultats FFR. `null` si `calendarResultsData` est
 * absent. Déduplique par code de rencontre (une même valeur peut apparaître
 * deux fois dans le flux RSC).
 */
export function parseFfrCalendarPage(html: string): PoolMatch[] | null {
  const calendar = readFfrJson(readFfrFlight(html), "calendarResultsData");
  if (!calendar || typeof calendar !== "object" || Array.isArray(calendar)) return null;

  const matches: PoolMatch[] = [];
  const seen = new Set<string>();
  for (const [roundKey, roundValue] of Object.entries(calendar as Record<string, unknown>)) {
    const round = Number.parseInt(roundKey, 10);
    if (!Number.isFinite(round)) continue;
    const listData = toRecords((roundValue as Json | null)?.listData);
    for (const raw of listData) {
      const code = toText(raw.id);
      if (code === "" || seen.has(code)) continue;
      seen.add(code);
      const home = (raw.competitionEquipeLocaleId ?? null) as Json | null;
      const away = (raw.competitionEquipeVisiteuseId ?? null) as Json | null;
      const when = toParisDateTime(raw.dateEffective);
      matches.push({
        code,
        round,
        date: when?.date ?? null,
        time: when?.time ?? null,
        homeKey: toText(home?.id),
        homeName: teamName(home),
        awayKey: toText(away?.id),
        awayName: teamName(away),
        venue: null,
        score: matchScore(raw),
      });
    }
  }
  return matches;
}
