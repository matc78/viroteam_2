import test from "node:test";
import assert from "node:assert/strict";
import { computeReactivity } from "./lockerReactivity";
import { LockerEvent, RsvpAnswer } from "./lockerTypes";

const H = 3600 * 1000;
const BASE = new Date("2026-12-01T00:00:00Z").getTime();
const at = (hours: number): Date => new Date(BASE + hours * H);

/** Convocation qui débute à `start` h, réponses `[membre, réponse, heure de la réponse actuelle]`. */
function convocation(
  id: string,
  start: number,
  answers: Array<[string, RsvpAnswer, number | null]>,
  members: string[] = ["a", "b", "c"]
): LockerEvent {
  const rsvp: Record<string, RsvpAnswer> = {};
  const answeredAt: Record<string, Date> = {};
  for (const [member, answer, hours] of answers) {
    rsvp[member] = answer;
    if (hours !== null) answeredAt[member] = at(hours);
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
    answeredAt,
    score: null,
  };
}

test("avance = début − heure de la réponse actuelle, en moyenne", () => {
  const events = [
    convocation("e1", 10, [["a", "yes", 4]]),
    convocation("e2", 20, [["a", "no", 10]]),
  ];
  // Avances : 6 h et 10 h.
  assert.equal(computeReactivity(events, ["a"], true).perPlayer.a?.avgLeadSec, 8 * 3600);
});

test("changement de réponse : l'heure du changement fait foi", () => {
  // Présent tôt puis Absent 1 h avant : answeredAt porte le changement.
  const events = [convocation("e1", 100, [["a", "no", 99]])];
  assert.equal(computeReactivity(events, ["a"], true).perPlayer.a?.avgLeadSec, 3600);
});

test("peut-être et sans réponse ne comptent pas", () => {
  const events = [
    convocation("e1", 10, [["a", "maybe", 1]]),
    convocation("e2", 10, [["a", "none", 1]]),
    convocation("e3", 10, []),
  ];
  const result = computeReactivity(events, ["a"], true);
  assert.deepEqual(result.perPlayer, {});
  assert.deepEqual(result.quickest, []);
});

test("réponse après le début : avance 0", () => {
  const events = [convocation("e1", 10, [["a", "yes", 15]])];
  assert.equal(computeReactivity(events, ["a"], true).perPlayer.a?.avgLeadSec, 0);
});

test("réponse sans horodatage : convocation ignorée", () => {
  const events = [convocation("e1", 10, [["a", "yes", null]])];
  const result = computeReactivity(events, ["a"], true);
  assert.deepEqual(result.perPlayer, {});
  assert.deepEqual(result.quickest, []);
});

test("moins de 3 réponses comptées : rang null", () => {
  const events = [
    convocation("e1", 10, [["a", "yes", 1]]),
    convocation("e2", 10, [["a", "yes", 1]]),
    convocation("e3", 10, [["a", "maybe", 1]]),
  ];
  const result = computeReactivity(events, ["a"], true);
  assert.equal(result.quickest[0].rank, null);
  assert.equal(result.slowest?.[0].rank, null);
});

function fiveMembers(): { events: LockerEvent[]; members: string[] } {
  const members = ["a", "b", "c", "d", "e"];
  // a répond 50 h avant, b 40 h… e 10 h avant.
  const answeredHour: Record<string, number> = { a: 50, b: 60, c: 70, d: 80, e: 90 };
  const events = ["e1", "e2", "e3"].map((id) =>
    convocation(
      id,
      100,
      members.map((m): [string, RsvpAnswer, number] => [m, "yes", answeredHour[m]]),
      members
    )
  );
  return { events, members };
}

test("classement : quickest par avance décroissante, slowest croissante (piquant)", () => {
  const { events, members } = fiveMembers();
  const result = computeReactivity(events, members, true);
  assert.deepEqual(
    result.quickest.map((e) => [e.memberId, e.value, e.rank]),
    [["a", 50 * 3600, 1], ["b", 40 * 3600, 2], ["c", 30 * 3600, 3], ["d", 20 * 3600, 4], ["e", 10 * 3600, 5]]
  );
  assert.deepEqual(
    result.slowest?.map((e) => [e.memberId, e.value]),
    [["e", 10 * 3600], ["d", 20 * 3600], ["c", 30 * 3600], ["b", 40 * 3600], ["a", 50 * 3600]]
  );
});

test("piquant coupé : quickest complet, pas de slowest, avance de chacun", () => {
  const { events, members } = fiveMembers();
  const result = computeReactivity(events, members, false);
  assert.deepEqual(result.quickest.map((e) => e.memberId), ["a", "b", "c", "d", "e"]);
  assert.equal(result.slowest, undefined);
  assert.deepEqual(result.perPlayer.a, { avgLeadSec: 50 * 3600 });
  assert.deepEqual(result.perPlayer.e, { avgLeadSec: 10 * 3600 });
});

test("membre hors convocation ignoré", () => {
  const events = [convocation("e1", 10, [["z", "yes", 1]], ["a"])];
  assert.deepEqual(computeReactivity(events, ["z"], true).perPlayer, {});
});
