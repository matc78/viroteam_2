import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { join } from "node:path";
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
  ffhbSeasonLabel,
  ffhbTeamUrl,
  parseFfhbUrl,
  type FfhbPoolRef,
} from "./ffhbUrl";

const BASE = "https://www.ffhandball.fr/competitions/saison-2026-2027-22/regional/regionale-2-masculine-32418";

test("parseFfhbUrl accepte une page de poule et ses variantes", () => {
  const ref: FfhbPoolRef = {
    seasonSlug: "saison-2026-2027-22",
    level: "regional",
    competition: "regionale-2-masculine-32418",
    competitionId: "32418",
    pool: "190525",
  };
  const url = `${BASE}/poule-190525/`;
  assert.deepEqual(parseFfhbUrl(url), ref);
  assert.equal(ffhbPoolUrl(ref), url);
  assert.deepEqual(parseFfhbUrl(`${BASE}/poule-190525/journee-3/`), ref);
  assert.deepEqual(parseFfhbUrl(`${BASE}/poule-190525/classements/`), ref);
  assert.deepEqual(parseFfhbUrl(`${BASE}/poule-190525`), ref);
  assert.deepEqual(
    parseFfhbUrl("http://ffhandball.fr/competitions/saison-2026-2027-22/regional/regionale-2-masculine-32418/poule-190525/"),
    ref,
  );
  const dep = parseFfhbUrl(
    "https://www.ffhandball.fr/competitions/saison-2025-2026-21/departemental/68-10-u13m-excellence-departementale-28665/poule-169444/",
  );
  assert.equal(dep?.competitionId, "28665");
  assert.equal(dep?.level, "departemental");

  assert.equal(parseFfhbUrl(`${BASE}/equipe-2119647/`), null);
  assert.equal(parseFfhbUrl("https://example.com/competitions/saison-2026-2027-22/regional/regionale-2-masculine-32418/poule-190525/"), null);
  assert.equal(parseFfhbUrl("https://www.ffhandball.fr/competitions/saison-2026-2027-22/pro/regionale-2-masculine-32418/poule-190525/"), null);
  assert.equal(parseFfhbUrl(`${BASE}/../poule-190525/`), null);
  assert.equal(parseFfhbUrl(`${BASE}%2Fx/poule-190525/`), null);
  assert.equal(parseFfhbUrl("pas un lien"), null);
  assert.equal(parseFfhbUrl(42), null);

  assert.equal(ffhbTeamUrl(ref, "2119647"), `${BASE}/equipe-2119647/`);
  assert.equal(ffhbIcsUrl(ref, "3103"), "https://competition-calendar.ffhandball.fr/c-32418/s-3103.ics");
  assert.equal(ffhbSeasonLabel(ref), "2026/2027");
  assert.equal(ffhbPoolKey(ref), "ffhb|saison-2026-2027-22|32418|190525");
});

const fixturesDir = join(__dirname, "..", "..", "src", "federation", "__fixtures__");
const lire = (nom: string) => readFileSync(join(fixturesDir, nom), "utf8");
const r2mPoule = lire("ffhb_r2m_poule.html");
const r2mEquipe = lire("ffhb_r2m_equipe.html");
const r2mIcs = lire("ffhb_r2m.ics");

/** Vérifie que `actual` contient au moins les champs de `expected`. */
function assertContient(actual: unknown, expected: Record<string, unknown>): void {
  const reduit: Record<string, unknown> = {};
  for (const k of Object.keys(expected)) reduit[k] = (actual as Record<string, unknown>)[k];
  assert.deepEqual(reduit, expected);
}

test("parseFfhbPoolPage lit l'intitulé de la poule", () => {
  assert.equal(parseFfhbPoolPage(r2mPoule).poolLabel, "REGIONALE 2 MASCULINE · R2M POULE 1");
});

test("parseFfhbPoolPage lit la première ligne du classement", () => {
  assertContient(parseFfhbPoolPage(r2mPoule).standings[0], {
    rank: 1,
    name: "LE CHESNAY YHB 1B",
    points: 22,
    played: 8,
    won: 7,
    drawn: 0,
    lost: 1,
    scoreFor: 255,
    scoreAgainst: 191,
    recentResults: ["win", "win", "win", "win", "win"],
  });
});

test("parseFfhbPoolPage convertit les derniers résultats", () => {
  const chelles = parseFfhbPoolPage(r2mPoule).standings.find((r) => r.name.includes("AS CHELLES"));
  assert.deepEqual(chelles?.recentResults, ["loss", "win", "draw", "loss", "win"]);
});

test("parseFfhbPoolPage ne garde que les équipes de la poule", () => {
  const page = parseFfhbPoolPage(r2mPoule);
  assert.equal(page.teams.length, page.standings.length);
  const noms = page.teams.map((t) => t.name);
  assert.ok(!noms.includes("TORCY HB MLV 1B"));
  assert.ok(!noms.includes("AS BONDY"));
  const chelles = page.teams.find((t) => t.name.includes("AS CHELLES"));
  assert.equal(chelles?.externalIds?.extEquipeId, "2119647");
  assert.equal(chelles?.externalIds?.extStructureId, "3103");
});

test("parseFfhbPoolPage donne un classement sur les poules jeunes et nationale", () => {
  assert.ok(parseFfhbPoolPage(lire("ffhb_u13m_poule.html")).standings.length > 0);
  assert.ok(parseFfhbPoolPage(lire("ffhb_n3m_poule.html")).standings.length > 0);
});

test("parseFfhbTeamMatches lit les 22 matchs et le premier", () => {
  const matches = parseFfhbTeamMatches(r2mEquipe, parseFfhbPoolPage(r2mPoule).teams);
  assert.equal(matches.length, 22);
  assertContient(matches[0], {
    code: "2629220",
    round: 1,
    date: "2026-09-12",
    time: "21:00",
    homeName: "AS CHELLES",
    awayName: "ENT. CHAVILLE - MEUDON",
    score: { home: 32, away: 23, sets: [] },
  });
});

test("parseFfhbTeamMatches repère un seul match nul", () => {
  const matches = parseFfhbTeamMatches(r2mEquipe, parseFfhbPoolPage(r2mPoule).teams);
  assert.equal(matches.filter((m) => m.score && m.score.home === m.score.away).length, 1);
});

test("parseFfhbTeamMatches laisse vide un match non programmé", () => {
  const matches = parseFfhbTeamMatches(r2mEquipe, parseFfhbPoolPage(r2mPoule).teams);
  const j22 = matches.find((m) => m.round === 22);
  assert.equal(j22?.date, null);
  assert.equal(j22?.time, null);
  assert.equal(j22?.score, null);
});

test("parseFfhbIcsVenues associe une rencontre à sa salle", () => {
  assert.equal(
    parseFfhbIcsVenues(r2mIcs).get("2629220"),
    "GERARD GALLAIS, RUE EMILE GUERRY 77500, CHELLES",
  );
});

test("readSmartfireComponent renvoie null sans composant", () => {
  assert.equal(readSmartfireComponent("<p>rien</p>", "x"), null);
});

test("parseFfhbPoolPage renvoie aucune équipe si la poule sélectionnée est absente", () => {
  const equipes = JSON.stringify({ equipes: [{ id: 1, libelle: "SANS POULE" }] }).replace(/"/g, "&quot;");
  const html = `<smartfire-component name='competitions---calendar-button' attributes="${equipes}"></smartfire-component>`;
  assert.deepEqual(parseFfhbPoolPage(html).teams, []);
});

/** Page équipe minimale portant [rencontres] dans le composant de liste. */
function pageEquipe(rencontres: Record<string, unknown>[]): string {
  const attributs = JSON.stringify({ rencontres }).replace(/"/g, "&quot;");
  return `<smartfire-component name='competitions---rencontre-list' attributes="${attributs}"></smartfire-component>`;
}

test("parseFfhbTeamMatches convertit une date en Z vers l'heure de Paris", () => {
  const [ete, hiver] = parseFfhbTeamMatches(
    pageEquipe([
      { ext_rencontreId: "1", date: "2026-09-12T19:00:00Z" },
      { ext_rencontreId: "2", date: "2026-12-05T19:00:00Z" },
    ]),
    [],
  );
  assert.equal(ete.date, "2026-09-12");
  assert.equal(ete.time, "21:00");
  assert.equal(hiver.time, "20:00");
});

test("parseFfhbTeamMatches passe au jour suivant quand l'heure de Paris dépasse minuit", () => {
  const [match] = parseFfhbTeamMatches(
    pageEquipe([{ ext_rencontreId: "1", date: "2026-09-12T23:30:00Z" }]),
    [],
  );
  assert.equal(match.date, "2026-09-13");
  assert.equal(match.time, "01:30");
});

test("parseFfhbTeamMatches ignore une rencontre sans identifiant", () => {
  const matches = parseFfhbTeamMatches(
    pageEquipe([{ ext_rencontreId: "", date: "2026-09-12T21:00:00+02:00" }, { ext_rencontreId: "7" }]),
    [],
  );
  assert.deepEqual(matches.map((m) => m.code), ["7"]);
});

test("parseFfhbTeamMatches ne garde que la poule liée quand elle est connue", () => {
  const html = pageEquipe([
    { ext_rencontreId: "1", extPouleId: "190525" },
    { ext_rencontreId: "2", extPouleId: "999" },
    { ext_rencontreId: "3" },
  ]);
  assert.deepEqual(parseFfhbTeamMatches(html, [], "190525").map((m) => m.code), ["1", "3"]);
  assert.deepEqual(parseFfhbTeamMatches(html, []).map((m) => m.code), ["1", "2", "3"]);
});
