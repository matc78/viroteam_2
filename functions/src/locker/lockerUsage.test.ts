import test from "node:test";
import assert from "node:assert/strict";
import { computeUsage, under15MemberIds, usageEligibleMemberIds } from "./lockerUsage";
import { UsageDay } from "./lockerTypes";

const people = {
  a: { name: "Anna", photoUrl: null },
  b: { name: "Hugo", photoUrl: null },
  c: { name: "Léo", photoUrl: null },
};

const day = (seconds: number, opens: number): UsageDay => ({ seconds, opens });

test("seuls les comptes éligibles", () => {
  const days = {
    a: [day(600, 3), day(1200, 2)],
    b: [day(300, 10)],
    c: [day(9000, 50)],
  };
  const result = computeUsage(days, ["a", "b"], people);
  assert.deepEqual(result.perPlayer, { a: { seconds: 1800, opens: 5 }, b: { seconds: 300, opens: 10 } });
  assert.equal(result.optedCount, 2);
  assert.deepEqual(result.mostTime, [
    { memberId: "a", value: 1800, rank: 1 },
    { memberId: "b", value: 300, rank: 2 },
  ]);
  assert.deepEqual(result.mostOpens, [
    { memberId: "b", value: 10, rank: 1 },
    { memberId: "a", value: 5, rank: 2 },
  ]);
});

test("moins de 2 ayant opté : listes vides", () => {
  const result = computeUsage({ a: [day(600, 3)], b: [day(300, 1)] }, ["a"], people);
  assert.equal(result.optedCount, 1);
  assert.deepEqual(result.mostTime, []);
  assert.deepEqual(result.mostOpens, []);
  assert.deepEqual(result.perPlayer, { a: { seconds: 600, opens: 3 } });
});

test("joueur U15 exclu même s'il a opté", () => {
  const teams = [
    { playerIds: ["a", "b", "c"], coachIds: [], category: "Sénior" },
    { playerIds: ["c"], coachIds: [], category: "U14" },
  ];
  const under15 = under15MemberIds(teams, "football");
  assert.deepEqual([...under15], ["c"]);
  const eligible = usageEligibleMemberIds(
    ["a", "b", "c"],
    { a: "uidA", b: "uidB", c: "uidC" },
    new Set(["uidA", "uidB", "uidC"]),
    under15
  );
  assert.deepEqual(eligible, ["a", "b"]);
  const result = computeUsage({ a: [day(60, 1)], b: [day(60, 1)], c: [day(9000, 99)] }, eligible, people);
  assert.equal(result.perPlayer.c, undefined);
  assert.deepEqual(result.mostTime.map((e) => e.memberId), ["a", "b"]);
});

test("sans compte ou sans opt-in : pas éligible", () => {
  const eligible = usageEligibleMemberIds(
    ["a", "b", "c"],
    { a: "uidA", b: "uidB" },
    new Set(["uidA", "uidC"]),
    new Set()
  );
  assert.deepEqual(eligible, ["a"]);
});

test("plafond par jour et seuil d'un jour mesuré", () => {
  const result = computeUsage(
    { a: [day(100_000, 900), day(10, 1)], b: [day(0, 0)] },
    ["a", "b"],
    people
  );
  assert.deepEqual(result.perPlayer.a, { seconds: 86_410, opens: 501 });
  // b a opté mais aucun jour mesuré : compté parmi les inscrits, pas classé.
  assert.equal(result.perPlayer.b, undefined);
  assert.equal(result.optedCount, 2);
  assert.deepEqual(result.mostTime.map((e) => e.memberId), ["a"]);
});

test("coach d'une équipe U15 qui joue en sénior : exclu de l'usage", () => {
  const teams = [
    { playerIds: ["a", "b"], coachIds: [], category: "Sénior" },
    { playerIds: ["x"], coachIds: ["b"], category: "U14" },
  ];
  const under15 = under15MemberIds(teams, "football");
  assert.ok(under15.has("b"));
  const eligible = usageEligibleMemberIds(
    ["a", "b"],
    { a: "uidA", b: "uidB" },
    new Set(["uidA", "uidB"]),
    under15
  );
  assert.deepEqual(eligible, ["a"]);
});
