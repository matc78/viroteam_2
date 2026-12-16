import test from "node:test";
import assert from "node:assert/strict";
import { ClubLockerTeam, computeClubLocker } from "./lockerClubStats";
import { LockerEvent, RsvpAnswer } from "./lockerTypes";

const NOW = new Date("2026-12-15T12:00:00Z");
const DAY = 24 * 60 * 60 * 1000;

function daysAgo(days: number): Date {
  return new Date(NOW.getTime() - days * DAY);
}

function event(id: string, days: number, overrides: Partial<LockerEvent> = {}): LockerEvent {
  return {
    id,
    type: "training",
    teamIds: ["t1"],
    teamMemberIds: ["a"],
    start: daysAgo(days),
    canceled: false,
    allTeams: false,
    rsvp: {},
    createdAt: null,
    firstRsvpAt: {},
    score: null,
    ...overrides,
  };
}

function match(id: string, days: number, us: number, them: number, forfeitByThem = false): LockerEvent {
  return event(id, days, {
    type: "match",
    score: { us, them, forfeitByUs: false, forfeitByThem },
  });
}

function rsvp(...answers: Array<[string, RsvpAnswer]>): Record<string, RsvpAnswer> {
  return Object.fromEntries(answers);
}

function clubTeam(
  teamId: string,
  name: string,
  players: Record<string, { yes: number; convoked: number }>,
  rosterSize = Object.keys(players).length,
  coachIds: string[] = []
): ClubLockerTeam {
  const doc: ClubLockerTeam["publicDoc"] = {
    teamId,
    windowStart: daysAgo(30),
    windowEnd: NOW,
    players: {},
    trophies: { presence: [], convocations: [], streak: [], quickest: [] },
    usageOptedCount: 0,
  };
  for (const [id, stats] of Object.entries(players)) {
    doc.players[id] = { name: id.toUpperCase(), photoUrl: null, streak: 0, bestStreak: 0, ...stats };
  }
  return { teamId, name, rosterSize, coachIds, publicDoc: doc };
}

test("joueur-coach : hors présence d'équipe et hors pilier", () => {
  const teams = [
    clubTeam(
      "t1",
      "Lions",
      { a: { yes: 3, convoked: 4 }, k: { yes: 0, convoked: 4 } },
      2,
      ["k"]
    ),
  ];
  const events = [1, 2, 3, 4].map((d) =>
    event(`e${d}`, d, { teamMemberIds: ["a", "k"], rsvp: rsvp(["a", "yes"], ["k", "yes"]) })
  );
  const result = computeClubLocker(teams, events, NOW);
  // Présence de t1 = celle de « a » seul (3/4), le coach k n'y pèse pas.
  assert.deepEqual(result.trophies.teamPresence, [{ memberId: "t1", value: 75, rank: 1 }]);
  assert.deepEqual(result.trophies.pillar.map((e) => e.memberId), ["a"]);
  assert.equal(result.people.k, undefined);
});

test("présence moyenne pondérée par convocations", () => {
  const teams = [
    clubTeam("t1", "Les Lions", { a: { yes: 9, convoked: 10 }, b: { yes: 0, convoked: 2 } }),
    clubTeam("t2", "Les Aigles", { c: { yes: 5, convoked: 10 } }),
  ];
  const { trophies } = computeClubLocker(teams, [], NOW);
  // t1 : 9/12 = 75 % (et non la moyenne des moyennes) ; t2 : 50 %.
  assert.deepEqual(trophies.teamPresence, [
    { memberId: "t1", value: 75, rank: 1 },
    { memberId: "t2", value: 50, rank: 2 },
  ]);
  assert.deepEqual(trophies.teamAbsence, [
    { memberId: "t2", value: 50, rank: 1 },
    { memberId: "t1", value: 25, rank: 2 },
  ]);
});

test("série de victoires s'arrête au premier nul", () => {
  const events = [match("m1", 10, 3, 0), match("m2", 5, 2, 2), match("m3", 3, 1, 0), match("m4", 1, 4, 1)];
  const { trophies } = computeClubLocker([clubTeam("t1", "Lions", { a: { yes: 1, convoked: 1 } })], events, NOW);
  assert.deepEqual(trophies.teamWinStreak, [{ memberId: "t1", value: 2, rank: 1 }]);
});

test("forfait adverse compte comme victoire", () => {
  const events = [match("m1", 5, 0, 0, true), match("m2", 2, 1, 0)];
  const { trophies } = computeClubLocker([clubTeam("t1", "Lions", { a: { yes: 1, convoked: 1 } })], events, NOW);
  assert.equal(trophies.teamWinStreak[0].value, 2);
});

test("pilier : membre de deux équipes cumulé une fois", () => {
  const teams = [
    clubTeam("t1", "Lions", { a: { yes: 2, convoked: 2 } }),
    clubTeam("t2", "Aigles", { a: { yes: 1, convoked: 1 } }),
  ];
  const events = [
    event("e1", 6, { teamIds: ["t1", "t2"], rsvp: rsvp(["a", "yes"]) }),
    event("e2", 5, { teamIds: ["t1"], rsvp: rsvp(["a", "yes"]) }),
    event("e3", 4, { teamIds: ["t2"], rsvp: rsvp(["a", "no"]) }),
  ];
  const result = computeClubLocker(teams, events, NOW);
  // 3 événements distincts (e1 une seule fois), 2 oui : 67 %, éligible.
  assert.deepEqual(result.trophies.pillar, [{ memberId: "a", value: 67, rank: 1 }]);
  assert.equal(result.people.a.teamName, "Lions");
  assert.equal(result.people.a.name, "A");
});

test("équipe sans événement : présence absente du classement (rang null)", () => {
  const teams = [
    clubTeam("t1", "Lions", { a: { yes: 3, convoked: 3 } }),
    clubTeam("t2", "Aigles", { b: { yes: 1, convoked: 2 } }),
    clubTeam("t3", "Vides", { c: { yes: 0, convoked: 0 } }),
  ];
  const { trophies, teams: teamsDoc } = computeClubLocker(teams, [], NOW);
  assert.deepEqual(trophies.teamPresence, [
    { memberId: "t1", value: 100, rank: 1 },
    { memberId: "t2", value: 50, rank: null },
  ]);
  assert.equal(teamsDoc.t3.name, "Vides");
  assert.deepEqual(trophies.tribe.map((e) => e.memberId).sort(), ["t1", "t2", "t3"]);
});
