import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import {
  parseFfrCalendarPage,
  parseFfrStandingsPage,
  readFfrJson,
} from "./ffrParser";
import { toParisDateTime } from "./ffhbParser";

const fixturesDir = join(__dirname, "..", "..", "src", "federation", "__fixtures__");
const lire = (nom: string) => readFileSync(join(fixturesDir, nom), "utf8");

const r2Classements = lire("ffr_r2_occitanie_classements.html");
const r2Calendrier = lire("ffr_r2_occitanie_calendrier.html");
const federale1Classements = lire("ffr_federale1_classements.html");
const federale1Calendrier = lire("ffr_federale1_calendrier.html");
const elite1fClassements = lire("ffr_elite1f_classements.html");
const elite1fCalendrier = lire("ffr_elite1f_calendrier.html");

/** Vérifie que `actual` contient au moins les champs de `expected`. */
function assertContient(actual: unknown, expected: Record<string, unknown>): void {
  const reduit: Record<string, unknown> = {};
  for (const k of Object.keys(expected)) reduit[k] = (actual as Record<string, unknown>)[k];
  assert.deepEqual(reduit, expected);
}

test("parseFfrStandingsPage lit le classement R2 Occitanie", () => {
  const page = parseFfrStandingsPage(r2Classements);
  assert.ok(page);
  assert.equal(page.poolLabel, "Régionale 2 - Championnat Territorial");
  assert.equal(page.standings.length, 9);
  assert.equal(page.teams.length, 9);
  assert.deepEqual(page.standings[0], {
    key: "473999",
    name: "Sidobre Montagne XV",
    rank: 1,
    points: 30,
    played: 8,
    won: 6,
    drawn: 1,
    lost: 1,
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
    scoreFor: 216,
    scoreAgainst: 150,
    bonusOffensive: 3,
    bonusDefensive: 1,
    recentResults: ["win", "loss", "win", "win", "win"],
  });
});

test("parseFfrCalendarPage lit le calendrier R2 Occitanie", () => {
  const matches = parseFfrCalendarPage(r2Calendrier);
  assert.ok(matches);
  assert.equal(matches.length, 72);
  assert.equal(new Set(matches.map((m) => m.code)).size, 72);

  const premier = matches.find((m) => m.code === "1578072");
  assertContient(premier, {
    round: 1,
    date: "2026-09-20",
    time: "17:00",
    homeKey: "474003",
    homeName: "Rugby Entente Du Cabardes",
    awayKey: "474002",
    awayName: "Jse Sp Caramanaise",
    venue: null,
    score: { home: 21, away: 20, sets: [] },
  });

  // Match encore « à venir » dans la fixture : pas de score inventé.
  const aVenir = matches.find((m) => m.code === "1578359");
  assert.equal(aVenir?.score, null);
});

test("toParisDateTime convertit le changement d'heure d'hiver", () => {
  const when = toParisDateTime("2026-10-25T14:00:00.000Z");
  assert.equal(when?.time, "15:00");
  assert.equal(when?.date, "2026-10-25");
});

test("parseFfrCalendarPage laisse le score null pour « En instance »", () => {
  const matches = parseFfrCalendarPage(federale1Calendrier);
  assert.ok(matches);
  const enInstance = matches.filter((m) => m.code === "1582357");
  assert.equal(enInstance.length, 1);
  assert.equal(enInstance[0].score, null);
});

test("parseFfr lit Fédérale 1 et Elite 1 F", () => {
  const fedStandings = parseFfrStandingsPage(federale1Classements);
  const fedMatches = parseFfrCalendarPage(federale1Calendrier);
  assert.equal(fedStandings?.standings.length, 12);
  assert.equal(fedMatches?.length, 132);
  assert.equal(new Set(fedMatches!.map((m) => m.code)).size, 132);

  const eliteStandings = parseFfrStandingsPage(elite1fClassements);
  const eliteMatches = parseFfrCalendarPage(elite1fCalendrier);
  assert.equal(eliteStandings?.standings.length, 10);
  assert.equal(eliteMatches?.length, 90);
  assert.equal(new Set(eliteMatches!.map((m) => m.code)).size, 90);
});

test("les clés calendrier sont un sous-ensemble du classement", () => {
  const fixtures: Array<[string, string]> = [
    [r2Classements, r2Calendrier],
    [federale1Classements, federale1Calendrier],
    [elite1fClassements, elite1fCalendrier],
  ];
  for (const [classementsHtml, calendrierHtml] of fixtures) {
    const standings = parseFfrStandingsPage(classementsHtml);
    const matches = parseFfrCalendarPage(calendrierHtml);
    assert.ok(standings && matches);
    const standingKeys = new Set(standings.standings.map((r) => r.key));
    for (const match of matches) {
      assert.ok(standingKeys.has(match.homeKey), `home ${match.homeKey}`);
      assert.ok(standingKeys.has(match.awayKey), `away ${match.awayKey}`);
    }
  }
});

test("parseFfr renvoie null sur un HTML vide", () => {
  assert.equal(parseFfrStandingsPage("<html></html>"), null);
  assert.equal(parseFfrCalendarPage("<html></html>"), null);
});

test("readFfrJson lit une valeur avec crochets dans une chaîne", () => {
  assert.deepEqual(readFfrJson('"a":[{"b":"]}"}]', "a"), [{ b: "]}" }]);
});

test("readFfrJson ignore une occurrence dont la valeur n'est pas un objet ou un tableau", () => {
  // Première occurrence : référence RSC (chaîne) ; deuxième : la vraie valeur.
  assert.deepEqual(readFfrJson('"rankingData":"$L5","rankingData":[{"ok":true}]', "rankingData"), [
    { ok: true },
  ]);
});

test("parseFfrCalendarPage compare etatMixte après normalize NFC", () => {
  const etatNfd = "terminé".normalize("NFD");
  assert.notEqual(etatNfd, "terminé");
  const flight = JSON.stringify(
    `"calendarResultsData":{"1":{"listData":[{"id":"99","etatMixte":${JSON.stringify(etatNfd)},"dateEffective":"2026-09-20T15:00:00.000Z","rencontreResultatLocaleFdmd":10,"rencontreResultatVisiteuseFdmd":5,"competitionEquipeLocaleId":{"id":"1","nom":"A"},"competitionEquipeVisiteuseId":{"id":"2","nom":"B"}}]}}`,
  );
  const html = `<html><title>Calendrier</title><script>self.__next_f.push([1,${flight}])</script></html>`;
  const matches = parseFfrCalendarPage(html);
  assert.ok(matches);
  assert.equal(matches.length, 1);
  assert.deepEqual(matches[0].score, { home: 10, away: 5, sets: [] });
});
