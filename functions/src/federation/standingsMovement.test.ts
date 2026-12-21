import test from "node:test";
import assert from "node:assert/strict";
import type { PoolStandingRow } from "./federationTypes";
import { applyRankMovement, weekIdOf } from "./standingsMovement";

function standingRow(key: string, rank: number, points: number, played = 10): PoolStandingRow {
  return {
    key, rank, name: key, points, played, won: 0, lost: 0, forfeits: 0,
    wins30: 0, wins31: 0, wins32: 0, losses23: 0, losses13: 0, losses03: 0,
    setsFor: 0, setsAgainst: 0, pointsFor: 0, pointsAgainst: 0,
    drawn: 0, scoreFor: 0, scoreAgainst: 0, bonusOffensive: 0, bonusDefensive: 0,
    recentResults: [],
  };
}

test("weekIdOf renvoie le lundi de la semaine", () => {
  assert.equal(weekIdOf("20261213"), "20261207"); // dimanche
  assert.equal(weekIdOf("20261207"), "20261207"); // lundi
  assert.equal(weekIdOf("20270102"), "20261228"); // à cheval sur l'année
});

test("applyRankMovement : première synchro sans flèche", () => {
  const result = applyRankMovement({
    previousRows: [],
    previousWeekId: null,
    nextRows: [standingRow("a", 1, 20)],
    weekId: "20261207",
  });
  assert.equal(result.rows[0].previousRank, null);
  assert.equal(result.rankWeekId, null);
});

test("applyRankMovement fige le rang de la semaine précédente au premier changement", () => {
  const previousRows = [
    { ...standingRow("a", 1, 20), previousRank: 2 },
    { ...standingRow("b", 2, 18), previousRank: 1 },
  ];
  const result = applyRankMovement({
    previousRows,
    previousWeekId: "20261130",
    nextRows: [standingRow("b", 1, 21, 11), standingRow("a", 2, 20, 11)],
    weekId: "20261207",
  });
  assert.deepEqual(
    result.rows.map((row) => [row.key, row.previousRank]),
    [["b", 2], ["a", 1]],
  );
  assert.equal(result.rankWeekId, "20261207");
});

test("applyRankMovement garde la référence pour un 2e match de la même semaine", () => {
  const result = applyRankMovement({
    previousRows: [
      { ...standingRow("b", 1, 21, 11), previousRank: 2 },
      { ...standingRow("a", 2, 20, 11), previousRank: 1 },
    ],
    previousWeekId: "20261207",
    nextRows: [standingRow("a", 1, 23, 12), standingRow("b", 2, 21, 11)],
    weekId: "20261207",
  });
  assert.deepEqual(
    result.rows.map((row) => [row.key, row.previousRank]),
    [["a", 1], ["b", 2]],
  );
  assert.equal(result.rankWeekId, "20261207");
});

test("applyRankMovement garde les flèches tant que le classement ne bouge pas", () => {
  const result = applyRankMovement({
    previousRows: [{ ...standingRow("a", 1, 20), previousRank: 3 }],
    previousWeekId: "20261130",
    nextRows: [standingRow("a", 1, 20)],
    weekId: "20261207",
  });
  assert.equal(result.rows[0].previousRank, 3);
  assert.equal(result.rankWeekId, "20261130");
});

test("applyRankMovement : équipe nouvelle sans rang de référence", () => {
  const result = applyRankMovement({
    previousRows: [standingRow("a", 1, 20)],
    previousWeekId: null,
    nextRows: [standingRow("a", 1, 23, 11), standingRow("z", 2, 0, 0)],
    weekId: "20261207",
  });
  assert.equal(result.rows[0].previousRank, 1);
  assert.equal(result.rows[1].previousRank, null);
});

test("applyRankMovement fige aussi les points et signale le gel", () => {
  const result = applyRankMovement({
    previousRows: [{ ...standingRow("a", 1, 20), previousRank: 1, previousPoints: 17 }],
    previousWeekId: "20261130",
    nextRows: [standingRow("a", 1, 23, 11)],
    weekId: "20261207",
  });
  assert.equal(result.rows[0].previousPoints, 20);
  assert.equal(result.frozen, true);
});

test("applyRankMovement garde les points de référence sans nouveau gel", () => {
  const result = applyRankMovement({
    previousRows: [{ ...standingRow("a", 1, 23, 11), previousRank: 1, previousPoints: 20 }],
    previousWeekId: "20261207",
    nextRows: [standingRow("a", 1, 25, 12)],
    weekId: "20261207",
  });
  assert.equal(result.rows[0].previousPoints, 20);
  assert.equal(result.frozen, false);
});
