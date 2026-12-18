import test from "node:test";
import assert from "node:assert/strict";
import { computeReactivity } from "./lockerReactivity";
import { LockerEvent, RsvpAnswer } from "./lockerTypes";

const H = 3600 * 1000;
const BASE = new Date("2026-12-01T00:00:00Z").getTime();
const at = (hours: number): Date => new Date(BASE + hours * H);

/** Convocation créée à `created` h, début à `start` h, réponses `[membre, réponse, heure de première réponse]`. */
function convocation(
  id: string,
  created: number | null,
  start: number,
  answers: Array<[string, RsvpAnswer, number | null]>,
  members: string[] = ["a", "b", "c"]
): LockerEvent {
  const rsvp: Record<string, RsvpAnswer> = {};
  const firstRsvpAt: Record<string, Date> = {};
  for (const [member, answer, hours] of answers) {
    rsvp[member] = answer;
    if (hours !== null) firstRsvpAt[member] = at(hours);
  }
  return {
    id,
    type: "training",
    teamIds: ["t1"],
    teamMemberIds: members,
    start: at(start),
    canceled: false,
    allTeams: false,
    rsvp,
    createdAt: created === null ? null : at(created),
    firstRsvpAt,
    score: null,
  };
}

test("première réponse tôt puis changement la veille : reste rapide", () => {
  // La première réponse (1 h après création) est portée par firstRsvpAt, pas par le changement tardif.
  const events = [
    convocation("e1", 0, 100, [["a", "no", 1]]),
    convocation("e2", 0, 100, [["a", "yes", 1]]),
    convocation("e3", 0, 100, [["a", "yes", 1]]),
  ];
  const result = computeReactivity(events, ["a"], true);
  assert.equal(result.perPlayer.a?.medianDelaySec, 3600);
  assert.equal(result.perPlayer.a?.avgLeadSec, 99 * 3600);
});

test("sans réponse = début − createdAt", () => {
  const events = [convocation("e1", 0, 48, [])];
  const result = computeReactivity(events, ["a"], true);
  assert.equal(result.perPlayer.a?.medianDelaySec, 48 * 3600);
  assert.equal(result.perPlayer.a?.unanswered, 1);
  assert.equal(result.perPlayer.a?.avgLeadSec, null);
});

test("réponse « none » = sans réponse", () => {
  const events = [convocation("e1", 0, 10, [["a", "none", 5]])];
  assert.equal(computeReactivity(events, ["a"], true).perPlayer.a?.unanswered, 1);
});

test("événement sans createdAt ignoré", () => {
  const events = [convocation("e1", null, 48, [["a", "yes", 1]])];
  const result = computeReactivity(events, ["a"], true);
  assert.deepEqual(result.perPlayer, {});
  assert.deepEqual(result.quickest, []);
});

test("createdAt après le début ignoré", () => {
  const events = [convocation("e1", 50, 48, [["a", "yes", 51]])];
  assert.deepEqual(computeReactivity(events, ["a"], true).perPlayer, {});
});

test("réponse avant createdAt bornée à 0", () => {
  const events = [convocation("e1", 10, 48, [["a", "yes", 5]])];
  const result = computeReactivity(events, ["a"], true);
  assert.equal(result.perPlayer.a?.medianDelaySec, 0);
  assert.equal(result.perPlayer.a?.avgLeadSec, 43 * 3600);
});

test("médiane et non moyenne", () => {
  const events = [
    convocation("e1", 0, 100, [["a", "yes", 1]]),
    convocation("e2", 0, 100, [["a", "yes", 2]]),
    convocation("e3", 0, 100, [["a", "yes", 90]]),
  ];
  assert.equal(computeReactivity(events, ["a"], true).perPlayer.a?.medianDelaySec, 2 * 3600);
});

test("avgLeadSec = moyenne des débuts − premières réponses", () => {
  const events = [
    convocation("e1", 0, 10, [["a", "yes", 4]]),
    convocation("e2", 0, 20, [["a", "no", 10]]),
    convocation("e3", 0, 30, []),
  ];
  // Avances : 6 h et 10 h ; l'événement sans réponse n'y compte pas.
  assert.equal(computeReactivity(events, ["a"], true).perPlayer.a?.avgLeadSec, 8 * 3600);
});

test("moins de 3 convocations : rang null", () => {
  const events = [
    convocation("e1", 0, 10, [["a", "yes", 1]]),
    convocation("e2", 0, 10, [["a", "yes", 1]]),
  ];
  const result = computeReactivity(events, ["a"], true);
  assert.equal(result.quickest[0].rank, null);
  assert.equal(result.slowest?.[0].rank, null);
});

function fiveMembers(): { events: LockerEvent[]; members: string[] } {
  const members = ["a", "b", "c", "d", "e"];
  const delay: Record<string, number> = { a: 1, b: 2, c: 3, d: 4, e: 5 };
  const events = ["e1", "e2", "e3"].map((id) =>
    convocation(
      id,
      0,
      100,
      members.map((m): [string, RsvpAnswer, number] => [m, "yes", delay[m]]),
      members
    )
  );
  return { events, members };
}

test("classement : quickest croissant, slowest décroissant (piquant)", () => {
  const { events, members } = fiveMembers();
  const result = computeReactivity(events, members, true);
  assert.deepEqual(
    result.quickest.map((e) => [e.memberId, e.value, e.rank]),
    [["a", 3600, 1], ["b", 7200, 2], ["c", 10800, 3], ["d", 14400, 4], ["e", 18000, 5]]
  );
  assert.deepEqual(result.slowest?.map((e) => e.memberId), ["e", "d", "c", "b", "a"]);
});

test("piquant coupé : quickest à 3 entrées, pas de slowest, délai médian du top 3 seulement, jamais unanswered", () => {
  const { events, members } = fiveMembers();
  const result = computeReactivity(events, members, false);
  assert.deepEqual(result.quickest.map((e) => e.memberId), ["a", "b", "c"]);
  assert.equal(result.slowest, undefined);
  assert.deepEqual(result.perPlayer.a, { medianDelaySec: 3600, avgLeadSec: 99 * 3600 });
  assert.deepEqual(result.perPlayer.c, { medianDelaySec: 3 * 3600, avgLeadSec: 97 * 3600 });
  assert.deepEqual(result.perPlayer.d, { avgLeadSec: 96 * 3600 });
  assert.equal("unanswered" in (result.perPlayer.a ?? {}), false);
});

test("réponse après le début : délai borné à début − createdAt, avance à 0", () => {
  const events = [convocation("e1", 0, 10, [["a", "yes", 15]])];
  const result = computeReactivity(events, ["a"], true);
  assert.equal(result.perPlayer.a?.medianDelaySec, 10 * 3600);
  assert.equal(result.perPlayer.a?.avgLeadSec, 0);
});

test("médiane d'un nombre pair de convocations = moyenne des deux centrales", () => {
  const events = [
    convocation("e1", 0, 100, [["a", "yes", 1]]),
    convocation("e2", 0, 100, [["a", "yes", 2]]),
    convocation("e3", 0, 100, [["a", "yes", 4]]),
    convocation("e4", 0, 100, [["a", "yes", 40]]),
  ];
  assert.equal(computeReactivity(events, ["a"], true).perPlayer.a?.medianDelaySec, 3 * 3600);
});

test("réponse sans horodatage : convocation ignorée", () => {
  const events = [convocation("e1", 0, 10, [["a", "yes", null]])];
  const result = computeReactivity(events, ["a"], true);
  assert.deepEqual(result.perPlayer, {});
  assert.deepEqual(result.quickest, []);
});
