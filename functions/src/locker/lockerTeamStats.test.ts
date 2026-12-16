import test from "node:test";
import assert from "node:assert/strict";
import { computeTeamLocker, pickOfficialLineup } from "./lockerTeamStats";
import { rankEntries } from "./lockerRank";
import { LockerEvent, LockerTeamInput, RsvpAnswer } from "./lockerTypes";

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
    teamMemberIds: ["a", "b", "c"],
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

function rsvp(...answers: Array<[string, RsvpAnswer]>): Record<string, RsvpAnswer> {
  return Object.fromEntries(answers);
}

function team(overrides: Partial<LockerTeamInput> = {}): LockerTeamInput {
  return {
    teamId: "t1",
    playerIds: ["a", "b", "c"],
    coachIds: [],
    sparringIds: [],
    spicy: false,
    people: {
      a: { name: "Anna", photoUrl: null },
      b: { name: "Hugo", photoUrl: null },
      c: { name: "Léo", photoUrl: null },
    },
    ...overrides,
  };
}

test("présence : yes / convoqué arrondi, rang null sous 3 convocations", () => {
  const events = [
    event("e1", 1, { rsvp: rsvp(["a", "yes"], ["b", "yes"]), teamMemberIds: ["a", "b"] }),
    event("e2", 2, { rsvp: rsvp(["a", "yes"], ["b", "no"]), teamMemberIds: ["a", "b"] }),
    event("e3", 3, { rsvp: rsvp(["a", "yes"]), teamMemberIds: ["a"] }),
    event("e4", 4, { rsvp: rsvp(["a", "no"]), teamMemberIds: ["a"] }),
  ];
  const { publicDoc } = computeTeamLocker(team(), events, {}, NOW);
  const presence = publicDoc.trophies.presence;
  assert.deepEqual(presence[0], { memberId: "a", value: 75, rank: 1 });
  assert.deepEqual(presence[1], { memberId: "b", value: 50, rank: null });
  assert.equal(presence.length, 2);
});

test("ex aequo : même rang puis ordre alphabétique", () => {
  const people = {
    a: { name: "Anna", photoUrl: null },
    b: { name: "Léo", photoUrl: null },
    c: { name: "Hugo", photoUrl: null },
  };
  const ranked = rankEntries(
    [
      { memberId: "b", value: 90, eligible: true },
      { memberId: "c", value: 90, eligible: true },
      { memberId: "a", value: 50, eligible: true },
      { memberId: "x", value: 100, eligible: false },
    ],
    people
  );
  assert.deepEqual(
    ranked.map((r) => r.rank),
    [1, 1, 3, null]
  );
  assert.deepEqual(
    ranked.map((r) => r.memberId),
    ["c", "b", "a", "x"]
  );
});

test("fenêtre : événement d'il y a 31 jours, annulé, allTeams ou futur ignorés", () => {
  const all = ["a"];
  const events = [
    event("ok", 5, { teamMemberIds: all, rsvp: rsvp(["a", "yes"]) }),
    event("vieux", 31, { teamMemberIds: all }),
    event("annule", 2, { teamMemberIds: all, canceled: true }),
    event("special", 2, { teamMemberIds: all, allTeams: true }),
    event("futur", -1, { teamMemberIds: all }),
    event("autre", 2, { teamMemberIds: all, teamIds: ["t2"] }),
  ];
  const { publicDoc } = computeTeamLocker(team(), events, {}, NOW);
  assert.equal(publicDoc.players.a.convoked, 1);
  assert.equal(publicDoc.windowEnd, NOW);
  assert.equal(publicDoc.windowStart.getTime(), NOW.getTime() - 30 * DAY);
});

test("absences = convocations sans yes (no + maybe + none), absentes du document si spicy false", () => {
  const events = [
    event("e1", 1, { rsvp: rsvp(["a", "no"]), teamMemberIds: ["a"] }),
    event("e2", 2, { rsvp: rsvp(["a", "maybe"]), teamMemberIds: ["a"] }),
    event("e3", 3, { teamMemberIds: ["a"] }),
    event("e4", 4, { rsvp: rsvp(["a", "yes"]), teamMemberIds: ["a"] }),
  ];
  const calm = computeTeamLocker(team(), events, {}, NOW).publicDoc;
  assert.equal(calm.trophies.absences, undefined);
  assert.equal(calm.players.a.absences, undefined);
  const spicy = computeTeamLocker(team({ spicy: true }), events, {}, NOW).publicDoc;
  assert.equal(spicy.players.a.absences, 3);
  assert.deepEqual(spicy.trophies.absences?.[0], { memberId: "a", value: 3, rank: 1 });
});

test("séries : streak = série de yes en cours (fin chronologique), bestStreak = plus longue", () => {
  const answers: RsvpAnswer[] = ["yes", "yes", "yes", "no", "yes", "yes"];
  const events = answers.map((answer, i) =>
    event(`e${i}`, 10 - i, { teamMemberIds: ["a"], rsvp: rsvp(["a", answer]) })
  );
  const { publicDoc } = computeTeamLocker(team(), events, {}, NOW);
  assert.equal(publicDoc.players.a.streak, 2);
  assert.equal(publicDoc.players.a.bestStreak, 3);
  assert.deepEqual(publicDoc.trophies.streak[0], { memberId: "a", value: 3, rank: 1 });
});

test("joueur-coach : chiffres dans players, absent de tous les classements ; hors playerIds exclu", () => {
  const yesAll = rsvp(["a", "yes"], ["b", "yes"]);
  const events = [
    event("m1", 1, { type: "match", teamMemberIds: ["a", "b", "z"], rsvp: yesAll }),
    event("e2", 2, { teamMemberIds: ["a", "b"], rsvp: yesAll }),
    event("e3", 3, { teamMemberIds: ["a", "b"], rsvp: yesAll }),
  ];
  const input = team({ playerIds: ["a", "b"], coachIds: ["b", "c"], spicy: true });
  const { publicDoc, staffDoc } = computeTeamLocker(input, events, { m1: ["b"] }, NOW);
  assert.deepEqual(Object.keys(publicDoc.players).sort(), ["a", "b"]);
  assert.equal(publicDoc.players.b.convoked, 3);
  assert.equal(publicDoc.players.b.yes, 3);
  // Usage : personne n'a opté, listes vides (vérifié à part).
  const { quickest, slowest, mostTime, mostOpens, ...rankings } = publicDoc.trophies;
  assert.deepEqual([quickest, slowest, mostTime, mostOpens], [[], [], [], []]);
  for (const entries of Object.values(rankings)) {
    assert.deepEqual(
      (entries ?? []).map((r) => r.memberId),
      ["a"]
    );
  }
  assert.deepEqual(staffDoc.starts, []);
  assert.deepEqual(staffDoc.bench, [{ memberId: "a", value: 1, rank: 1 }]);
});

test("titulaire et banc : seulement matchs avec compo ; banc = convoqué + yes + hors compo ; sparrings exclus du banc et des convocations", () => {
  const yesAll = rsvp(["a", "yes"], ["b", "yes"], ["c", "yes"]);
  const events = [
    event("m1", 2, { type: "match", rsvp: yesAll }),
    event("m2", 3, { type: "match", rsvp: yesAll }),
    event("t1", 4, { rsvp: yesAll }),
  ];
  const lineups = { m1: ["a"], t1: ["a", "b", "c"] };
  const { publicDoc, staffDoc } = computeTeamLocker(
    team({ sparringIds: ["c"], spicy: true }),
    events,
    lineups,
    NOW
  );
  assert.deepEqual(staffDoc.starts, [{ memberId: "a", value: 1, rank: 1 }]);
  assert.deepEqual(staffDoc.bench, [{ memberId: "b", value: 1, rank: 1 }]);
  // Mode piquant coupé : roi du banc absent, titulaires inchangés.
  const calm = computeTeamLocker(team({ sparringIds: ["c"] }), events, lineups, NOW).staffDoc;
  assert.equal("bench" in calm, false);
  assert.deepEqual(calm.starts, staffDoc.starts);
  assert.deepEqual(
    publicDoc.trophies.convocations.map((r) => r.memberId),
    ["a", "b"]
  );
  assert.equal(publicDoc.players.c.convoked, 3);
});

test("pickOfficialLineup prend la plus récente, null sans proposition", () => {
  assert.equal(pickOfficialLineup([]), null);
  const picked = pickOfficialLineup([
    { updatedAt: null, memberIds: ["x"] },
    { updatedAt: new Date("2026-12-01T00:00:00Z"), memberIds: ["old"] },
    { updatedAt: new Date("2026-12-10T00:00:00Z"), memberIds: ["new"] },
  ]);
  assert.deepEqual(picked, ["new"]);
  assert.deepEqual(pickOfficialLineup([{ updatedAt: null, memberIds: ["x"] }]), ["x"]);
});

test("réactivité : joueurs classés et trophée quickest, coach exclu", () => {
  const created = new Date(NOW.getTime() - 10 * DAY);
  const events = [1, 2, 3].map((d) =>
    event(`r${d}`, d, {
      createdAt: created,
      rsvp: rsvp(["a", "yes"], ["b", "yes"]),
      firstRsvpAt: { a: new Date(created.getTime() + 3600 * 1000), b: new Date(created.getTime() + 7200 * 1000) },
      teamMemberIds: ["a", "b"],
    })
  );
  const { publicDoc } = computeTeamLocker(team({ playerIds: ["a", "b"], coachIds: ["b"] }), events, {}, NOW);
  assert.deepEqual(publicDoc.trophies.quickest, [{ memberId: "a", value: 3600, rank: 1 }]);
  // Podium de l'éclair hors piquant : délai médian publié en plus de l'avance.
  assert.deepEqual(publicDoc.players.a.reactivity, { medianDelaySec: 3600, avgLeadSec: 687600 });
  assert.equal(publicDoc.trophies.slowest, undefined);
});

test("équipe sans événement : trophées vides, players présents à zéro", () => {
  const { publicDoc, staffDoc } = computeTeamLocker(team({ spicy: true }), [], {}, NOW);
  assert.deepEqual(publicDoc.trophies, {
    presence: [],
    convocations: [],
    streak: [],
    absences: [],
    quickest: [],
    slowest: [],
    mostTime: [],
    mostOpens: [],
  });
  assert.equal(Object.keys(publicDoc.players).length, 3);
  assert.deepEqual(publicDoc.players.a, {
    name: "Anna",
    photoUrl: null,
    convoked: 0,
    yes: 0,
    absences: 0,
    streak: 0,
    bestStreak: 0,
  });
  assert.deepEqual(staffDoc, { teamId: "t1", starts: [], bench: [] });
});

test("usage : joueurs ayant opté classés, joueur-coach ignoré, compteur d'inscrits", () => {
  const { publicDoc } = computeTeamLocker(
    team({
      coachIds: ["c"],
      usage: {
        days: {
          a: [{ seconds: 600, opens: 2 }],
          b: [{ seconds: 1200, opens: 1 }],
          c: [{ seconds: 5000, opens: 9 }],
        },
        eligibleIds: ["a", "b", "c"],
      },
    }),
    [],
    {},
    NOW
  );
  assert.equal(publicDoc.usageOptedCount, 2);
  assert.deepEqual(publicDoc.players.a.usage, { seconds: 600, opens: 2 });
  assert.equal(publicDoc.players.c.usage, undefined);
  assert.deepEqual(publicDoc.trophies.mostTime?.map((e) => e.memberId), ["b", "a"]);
  assert.deepEqual(publicDoc.trophies.mostOpens?.map((e) => e.memberId), ["a", "b"]);
});

test("usage : sans opt-in, aucun chiffre et listes vides", () => {
  const { publicDoc } = computeTeamLocker(team(), [], {}, NOW);
  assert.equal(publicDoc.usageOptedCount, 0);
  assert.deepEqual(publicDoc.trophies.mostTime, []);
  assert.equal(publicDoc.players.a.usage, undefined);
});
