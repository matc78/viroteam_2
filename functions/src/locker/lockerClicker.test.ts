import test from "node:test";
import assert from "node:assert/strict";
import {
  CLICKER_REFUSAL,
  clickerRank,
  clickerRankTeamIndex,
  nextRecord,
  parisIsoWeekKey,
  parseClickerState,
  seasonEntries,
  startRefusal,
  submitRefusal,
  validateClickerScore,
  type ClickerState,
} from "./lockerClicker";
import { seasonKeyOf } from "./lockerSeason";

const AT = new Date("2026-12-16T10:00:00Z");
const LATER = new Date("2026-12-23T10:00:00Z");

function state(overrides: Partial<ClickerState> = {}): ClickerState {
  return {
    lastWeek: "2026-W51",
    gameId: "g1",
    gameSubmitted: false,
    best: 0,
    bestAt: null,
    seasonKey: null,
    ...overrides,
  };
}

test("semaine ISO Paris : dimanche 23 h 59 et lundi 0 h 01", () => {
  // Hiver (UTC+1) : dimanche 20/12 23 h 59 Paris = 22 h 59 UTC.
  assert.equal(parisIsoWeekKey(new Date("2026-12-20T22:59:00Z")), "2026-W51");
  // Lundi 21/12 0 h 01 Paris = dimanche 23 h 01 UTC : déjà la semaine suivante.
  assert.equal(parisIsoWeekKey(new Date("2026-12-20T23:01:00Z")), "2026-W52");
  // Été (UTC+2) : lundi 29/06 0 h 01 Paris = dimanche 22 h 01 UTC.
  assert.equal(parisIsoWeekKey(new Date("2026-06-28T21:59:00Z")), "2026-W26");
  assert.equal(parisIsoWeekKey(new Date("2026-06-28T22:01:00Z")), "2026-W27");
});

test("semaine ISO Paris : année ISO autour du nouvel an", () => {
  // Jeudi 31/12/2026 → semaine 53 de 2026 ; vendredi 1/1/2027 aussi.
  assert.equal(parisIsoWeekKey(new Date("2026-12-31T12:00:00Z")), "2026-W53");
  assert.equal(parisIsoWeekKey(new Date("2027-01-01T12:00:00Z")), "2026-W53");
  // Lundi 4/1/2027 0 h 01 Paris → 2027-W01.
  assert.equal(parisIsoWeekKey(new Date("2027-01-03T23:01:00Z")), "2027-W01");
  // Lundi 29/12/2025 → 2026-W01.
  assert.equal(parisIsoWeekKey(new Date("2025-12-29T12:00:00Z")), "2026-W01");
});

test("seasonKey : date Paris de la fin de saison, ou none", () => {
  assert.equal(seasonKeyOf(null), "none");
  // 30/06 22 h UTC = 1/7 0 h Paris.
  assert.equal(seasonKeyOf(new Date("2027-06-30T22:00:00Z")), "2027-07-01");
  assert.equal(seasonKeyOf(new Date("2027-06-30T10:00:00Z")), "2027-06-30");
});

test("score 201 refusé, 200 accepté", () => {
  assert.equal(validateClickerScore({ taps: 200, durationMs: 10_000 }), true);
  assert.equal(validateClickerScore({ taps: 201, durationMs: 10_000 }), false);
  assert.equal(validateClickerScore({ taps: 0, durationMs: 10_000 }), true);
  assert.equal(validateClickerScore({ taps: -1, durationMs: 10_000 }), false);
  assert.equal(validateClickerScore({ taps: 12.5, durationMs: 10_000 }), false);
  assert.equal(validateClickerScore({ taps: "50", durationMs: 10_000 }), false);
});

test("durée 9 499 refusée", () => {
  assert.equal(validateClickerScore({ taps: 80, durationMs: 9_499 }), false);
  assert.equal(validateClickerScore({ taps: 80, durationMs: 9_500 }), true);
  assert.equal(validateClickerScore({ taps: 80, durationMs: 12_000 }), true);
  assert.equal(validateClickerScore({ taps: 80, durationMs: 12_001 }), false);
  assert.equal(validateClickerScore({ taps: 80, durationMs: Number.NaN }), false);
});

test("record seulement s'il progresse", () => {
  const current = { best: 90, bestAt: AT, seasonKey: "2027-06-30" };
  assert.deepEqual(nextRecord(current, { taps: 80, at: LATER }, "2027-06-30"), {
    best: 90,
    bestAt: AT,
    improved: false,
  });
  assert.deepEqual(nextRecord(current, { taps: 90, at: LATER }, "2027-06-30"), {
    best: 90,
    bestAt: AT,
    improved: false,
  });
  assert.deepEqual(nextRecord(current, { taps: 91, at: LATER }, "2027-06-30"), {
    best: 91,
    bestAt: LATER,
    improved: true,
  });
  // Score refusé : rien ne change.
  assert.deepEqual(nextRecord(current, null, "2027-06-30"), { best: 90, bestAt: AT, improved: false });
  // Premier score de 0 : jamais un record.
  assert.deepEqual(nextRecord(null, { taps: 0, at: LATER }, "2027-06-30"), {
    best: 0,
    bestAt: null,
    improved: false,
  });
});

test("nouvelle saison repart de zéro", () => {
  const oldSeason = { best: 150, bestAt: AT, seasonKey: "2026-06-30" };
  assert.deepEqual(nextRecord(oldSeason, { taps: 40, at: LATER }, "2027-06-30"), {
    best: 40,
    bestAt: LATER,
    improved: true,
  });
  // Score refusé en début de saison : aucun record de la saison.
  assert.deepEqual(nextRecord(oldSeason, null, "2027-06-30"), { best: 0, bestAt: null, improved: false });
});

test("partie déjà jouée cette semaine refusée", () => {
  assert.equal(startRefusal(null, "2026-W51"), null);
  assert.equal(startRefusal(state({ lastWeek: "2026-W50" }), "2026-W51"), null);
  assert.equal(startRefusal(state({ lastWeek: "2026-W51" }), "2026-W51"), CLICKER_REFUSAL.alreadyPlayed);
  // Partie lancée puis abandonnée : la semaine reste consommée.
  assert.equal(
    startRefusal(state({ lastWeek: "2026-W51", gameSubmitted: false }), "2026-W51"),
    CLICKER_REFUSAL.alreadyPlayed
  );
});

test("gameId déjà soumis refusé", () => {
  assert.equal(submitRefusal(state(), "g1"), null);
  assert.equal(submitRefusal(state({ gameSubmitted: true }), "g1"), CLICKER_REFUSAL.alreadySubmitted);
  assert.equal(submitRefusal(state(), "autre"), CLICKER_REFUSAL.unknownGame);
  assert.equal(submitRefusal(null, "g1"), CLICKER_REFUSAL.unknownGame);
  assert.equal(submitRefusal(state({ gameId: null }), "g1"), CLICKER_REFUSAL.unknownGame);
});

test("parseClickerState : document absent ou partiel", () => {
  assert.equal(parseClickerState(undefined), null);
  assert.deepEqual(parseClickerState({ lastWeek: "2026-W51", gameId: "g1" }), state());
  const parsed = parseClickerState({ best: 70, bestAt: { toDate: () => AT }, seasonKey: "none" });
  assert.equal(parsed?.best, 70);
  assert.equal(parsed?.bestAt, AT);
});

test("records d'équipe : autre saison ignorée, rang compétition dans l'équipe", () => {
  const doc = {
    seasonKey: "2027-06-30",
    entries: { a: { best: 120 }, b: { best: 100 }, c: { best: 0 }, me: { best: 60 } },
  };
  assert.deepEqual(Object.keys(seasonEntries(doc, "2027-06-30")).sort(), ["a", "b", "me"]);
  assert.deepEqual(seasonEntries(doc, "2028-06-30"), {});
  assert.deepEqual(seasonEntries(undefined, "2027-06-30"), {});

  const bests = { a: 120, b: 100, me: 60 };
  // Mon record (à jour) remplace l'ancienne valeur de l'équipe.
  assert.equal(clickerRank(bests, "me", 100), 2);
  assert.equal(clickerRank(bests, "me", 130), 1);
  assert.equal(clickerRank(bests, "me", 50), 3);
  assert.equal(clickerRank({}, "me", 50), 1);
  assert.equal(clickerRank(bests, "me", 0), null);
});

test("clickerRankTeamIndex : équipe demandée si le compte y joue, sinon la première", () => {
  const teamIds = ["teamA", "teamB"];
  assert.equal(clickerRankTeamIndex(teamIds, "teamB"), 1);
  assert.equal(clickerRankTeamIndex(teamIds, "teamA"), 0);
  assert.equal(clickerRankTeamIndex(teamIds, "teamC"), 0);
  assert.equal(clickerRankTeamIndex(teamIds, undefined), 0);
  assert.equal(clickerRankTeamIndex(teamIds, 42), 0);
});
