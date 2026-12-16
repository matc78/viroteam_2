import test from "node:test";
import assert from "node:assert/strict";
import { buildClickerRecords, parseClickerSeasonRecord } from "./lockerClickerRecords";

const AT = new Date("2026-12-01T10:00:00Z");
const people = {
  a: { name: "Anna", photoUrl: "pa" },
  b: { name: "Hugo", photoUrl: null },
  c: { name: "Léo", photoUrl: null },
};

test("records : saison différente ignorée, joueur arrivé après son record recopié, joueur parti retiré", () => {
  const records = {
    // a : record de la saison, vient d'arriver dans l'équipe → recopié.
    a: { best: 87, at: AT, seasonKey: "2027-06-30" },
    // b : record d'une autre saison → ignoré.
    b: { best: 120, at: AT, seasonKey: "2026-06-30" },
    // c : record de la saison mais n'est plus joueur de l'équipe → retiré.
    c: { best: 95, at: AT, seasonKey: "2027-06-30" },
  };
  const { entries } = buildClickerRecords(records, ["a", "b"], "2027-06-30", people);
  assert.deepEqual(entries, { a: { best: 87, at: AT, name: "Anna", photoUrl: "pa" } });
});

test("records : score nul ignoré", () => {
  const { entries } = buildClickerRecords(
    { a: { best: 0, at: AT, seasonKey: "none" } },
    ["a"],
    "none",
    people
  );
  assert.deepEqual(entries, {});
});

test("lecture d'un record perso", () => {
  const bestAt = { toDate: () => AT };
  assert.deepEqual(parseClickerSeasonRecord({ best: 42, bestAt, seasonKey: "none" }), {
    best: 42,
    at: AT,
    seasonKey: "none",
  });
  assert.equal(parseClickerSeasonRecord({ best: 42, seasonKey: "none" }), null);
  assert.equal(parseClickerSeasonRecord({ lastWeek: "2026-W50" }), null);
});
