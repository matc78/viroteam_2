import test from "node:test";
import assert from "node:assert/strict";
import { parisDayId, seasonKeyOf } from "./lockerSeason";

test("clé de saison : date Paris de la fin de saison", () => {
  assert.equal(seasonKeyOf(new Date("2027-06-30T10:00:00Z")), "2027-06-30");
});

test("clé de saison : 22 h 30 UTC l'été = lendemain à Paris", () => {
  assert.equal(seasonKeyOf(new Date("2027-06-30T22:30:00Z")), "2027-07-01");
});

test("clé de saison : 23 h 30 UTC l'hiver = lendemain à Paris", () => {
  assert.equal(seasonKeyOf(new Date("2026-12-31T23:30:00Z")), "2027-01-01");
});

test("clé de saison : sans fin de saison → none", () => {
  assert.equal(seasonKeyOf(null), "none");
  assert.equal(seasonKeyOf(new Date(Number.NaN)), "none");
});

test("jour d'usage : yyyymmdd Paris", () => {
  assert.equal(parisDayId(new Date("2026-12-15T23:30:00Z")), "20261216");
  assert.equal(parisDayId(new Date("2026-12-15T12:00:00Z")), "20261215");
});
