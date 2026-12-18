import test from "node:test";
import assert from "node:assert/strict";
import { lineupMemberIds, parseLockerEvent, parseLockerPerson } from "./lockerParse";

const ts = (iso: string) => ({ toDate: () => new Date(iso) });

test("startTime 20:30 le 20/12 (hiver) → 19:30Z", () => {
  const e = parseLockerEvent("e1", { date: ts("2026-12-20T00:00:00Z"), startTime: "20:30" });
  assert.equal(e?.start.toISOString(), "2026-12-20T19:30:00.000Z");
});

test("heure d'été : 20:30 le 20/06 → 18:30Z", () => {
  const e = parseLockerEvent("e1", { date: ts("2026-06-20T00:00:00Z"), startTime: "20:30" });
  assert.equal(e?.start.toISOString(), "2026-06-20T18:30:00.000Z");
});

test("ancienne écriture (minuit Paris la veille en UTC) → même jour calendaire", () => {
  const e = parseLockerEvent("e1", { date: ts("2026-12-19T23:00:00Z"), startTime: "10:00" });
  assert.equal(e?.start.toISOString(), "2026-12-20T09:00:00.000Z");
});

test("sans startTime → fin de journée à Paris", () => {
  const e = parseLockerEvent("e1", { date: ts("2026-12-20T00:00:00Z") });
  assert.equal(e?.start.toISOString(), "2026-12-20T22:59:00.000Z");
});

test("sans date → null", () => {
  assert.equal(parseLockerEvent("e1", { startTime: "10:00" }), null);
});

test("attendance v1 marquée par un coach ignorée", () => {
  const e = parseLockerEvent("e1", {
    date: ts("2026-12-20T00:00:00Z"),
    attendance: {
      a: { status: "present", markedBy: "coach1" },
      b: { status: "present" },
      c: "absent",
      d: "maybe",
    },
  });
  assert.deepEqual(e?.rsvp, { a: "none", b: "yes", c: "no", d: "maybe" });
});

test("rsvp prioritaire sur attendance", () => {
  const e = parseLockerEvent("e1", {
    date: ts("2026-12-20T00:00:00Z"),
    rsvp: { a: "no" },
    attendance: { a: "present", b: "present" },
  });
  assert.deepEqual(e?.rsvp, { a: "no", b: "yes" });
});

test("score, forfait, annulation, équipes", () => {
  const e = parseLockerEvent("e1", {
    date: ts("2026-12-20T00:00:00Z"),
    type: "match",
    canceled: true,
    teamIds: ["t1"],
    teamMemberIds: ["a"],
    score: { us: 3, them: 0, forfeit: "them" },
  });
  assert.equal(e?.canceled, true);
  assert.equal(e?.allTeams, false);
  assert.deepEqual(e?.teamIds, ["t1"]);
  assert.deepEqual(e?.score, { us: 3, them: 0, forfeitByUs: false, forfeitByThem: true });
  assert.equal(parseLockerEvent("e2", { date: ts("2026-12-20T00:00:00Z"), score: { us: 1 } })?.score, null);
});

test("slots + libéro → ids, clés hors 1..15 ignorées", () => {
  const ids = lineupMemberIds({
    slots: { "1": "a", "6": "b", "15": "c", "0": "x", "16": "y", z: "w", "2": "" },
    liberoId: "l",
  });
  assert.deepEqual(ids.sort(), ["a", "b", "c", "l"]);
});

test("personne : prénom + nom, sinon displayName ; photo du snapshot", () => {
  assert.deepEqual(parseLockerPerson({ firstName: "Léa", lastName: "Roux", snapshot: { avatarUrl: "u" } }), {
    name: "Léa Roux",
    photoUrl: "u",
  });
  assert.deepEqual(parseLockerPerson({ snapshot: { displayName: "Zoé" } }), { name: "Zoé", photoUrl: null });
});

test("rsvpFirstAt prioritaire, repli rsvpUpdatedAt", () => {
  const e = parseLockerEvent("e1", {
    date: ts("2026-12-20T00:00:00Z"),
    createdAt: ts("2026-12-01T10:00:00Z"),
    rsvp: { a: "yes", b: "no" },
    rsvpFirstAt: { a: ts("2026-12-02T08:00:00Z") },
    rsvpUpdatedAt: { a: ts("2026-12-10T08:00:00Z"), b: ts("2026-12-03T08:00:00Z") },
  });
  assert.equal(e?.createdAt?.toISOString(), "2026-12-01T10:00:00.000Z");
  assert.equal(e?.firstRsvpAt.a.toISOString(), "2026-12-02T08:00:00.000Z");
  assert.equal(e?.firstRsvpAt.b.toISOString(), "2026-12-03T08:00:00.000Z");
});

test("sans createdAt ni horodatage : createdAt null, firstRsvpAt vide", () => {
  const e = parseLockerEvent("e1", { date: ts("2026-12-20T00:00:00Z") });
  assert.equal(e?.createdAt, null);
  assert.deepEqual(e?.firstRsvpAt, {});
});
