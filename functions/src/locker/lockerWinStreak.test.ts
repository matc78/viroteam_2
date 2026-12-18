import test from "node:test";
import assert from "node:assert/strict";
import { isWin, seasonStartOf, seasonWinStreak } from "./lockerWinStreak";
import { parisLocalToDate } from "./lockerParse";
import { LockerEvent } from "./lockerTypes";

const NOW = new Date("2026-12-15T12:00:00Z");
const DAY = 24 * 60 * 60 * 1000;
const SEASON_START = new Date("2026-07-01T00:00:00Z");

function match(
  id: string,
  daysAgo: number,
  score: LockerEvent["score"],
  overrides: Partial<LockerEvent> = {}
): LockerEvent {
  return {
    id,
    type: "match",
    teamIds: ["t1"],
    teamMemberIds: [],
    start: new Date(NOW.getTime() - daysAgo * DAY),
    canceled: false,
    allTeams: false,
    rsvp: {},
    createdAt: null,
    firstRsvpAt: {},
    score,
    ...overrides,
  };
}

const win = { us: 3, them: 1, forfeitByUs: false, forfeitByThem: false };
const loss = { us: 0, them: 2, forfeitByUs: false, forfeitByThem: false };
const draw = { us: 1, them: 1, forfeitByUs: false, forfeitByThem: false };

test("série : victoires consécutives depuis le match noté le plus récent", () => {
  const matches = [match("m4", 30, win), match("m3", 20, draw), match("m2", 10, win), match("m1", 3, win)];
  assert.equal(seasonWinStreak(matches, SEASON_START, NOW), 2);
});

test("série : dernière rencontre perdue → 0", () => {
  assert.equal(seasonWinStreak([match("m2", 10, win), match("m1", 3, loss)], SEASON_START, NOW), 0);
});

test("série : aucun match noté → null", () => {
  assert.equal(seasonWinStreak([match("m1", 3, null), match("m2", 5, null)], SEASON_START, NOW), null);
});

test("série : un match annulé est ignoré", () => {
  const matches = [match("m2", 10, win), match("m1", 3, loss, { canceled: true })];
  assert.equal(seasonWinStreak(matches, SEASON_START, NOW), 1);
});

test("série : un match à venir est ignoré", () => {
  const matches = [match("m2", 10, win), match("m1", -2, loss)];
  assert.equal(seasonWinStreak(matches, SEASON_START, NOW), 1);
});

test("série : un match d'avant la saison ne compte pas", () => {
  const matches = [match("old", 200, win), match("m1", 3, win)];
  assert.equal(seasonWinStreak(matches, SEASON_START, NOW), 1);
});

test("série : forfait adverse = victoire", () => {
  const forfeit = { us: 0, them: 0, forfeitByUs: false, forfeitByThem: true };
  assert.equal(seasonWinStreak([match("m2", 10, win), match("m1", 3, forfeit)], SEASON_START, NOW), 2);
  assert.equal(isWin(forfeit), true);
});

test("série : l'ordre d'entrée est indifférent", () => {
  const matches = [match("m1", 3, win), match("m3", 20, loss), match("m2", 10, win)];
  assert.equal(seasonWinStreak(matches, SEASON_START, NOW), 2);
});

test("début de saison : lendemain de la fin, un an plus tôt, minuit Paris", () => {
  const end = parisLocalToDate(2027, 6, 30, 0, 0);
  assert.deepEqual(seasonStartOf(end, NOW), parisLocalToDate(2026, 7, 1, 0, 0));
});

test("début de saison : sans fin de saison, 365 jours avant maintenant", () => {
  assert.deepEqual(seasonStartOf(null, NOW), new Date(NOW.getTime() - 365 * DAY));
});
