import test from "node:test";
import assert from "node:assert/strict";
import type { PoolMatch } from "./ffvbParser";
import type { PoolStandingRow } from "./federationTypes";
import {
  applyRankMovement,
  emptyOverwriteError,
  federationEventId,
  federationPatchFingerprint,
  importConvocation,
  isImportedFederationEvent,
  isPastMatch,
  isScoreOnlyPatch,
  mergePoolMatches,
  planTeamSync,
  poolHasMatchInProgress,
  poolTeams,
  toEventFields,
  type ExistingFederationEvent,
  weekIdOf,
} from "./federationSyncUtils";

const VIROFLAY = "usm-de-viroflay";

function match(overrides: Partial<PoolMatch> = {}): PoolMatch {
  return {
    code: "1MBA005",
    round: 2,
    date: "2026-10-11",
    time: "15:00",
    homeKey: VIROFLAY,
    homeName: "USM DE VIROFLAY",
    awayKey: "marly-le-roi-volley-ball",
    awayName: "MARLY-LE-ROI VOLLEY-BALL",
    venue: "GAILLON",
    score: null,
    ...overrides,
  };
}

function existingFrom(m: PoolMatch, overrides: Partial<ExistingFederationEvent> = {}): ExistingFederationEvent {
  const fields = toEventFields(m, VIROFLAY)!;
  return {
    dateId: fields.dateId,
    startTime: fields.startTime,
    matchVenue: fields.matchVenue,
    location: fields.location,
    opponentName: fields.opponentName,
    score: fields.score,
    canceled: false,
    ...overrides,
  };
}

test("toEventFields : domicile, extérieur, score du point de vue du club", () => {
  const home = toEventFields(
    match({ score: { home: 3, away: 2, sets: ["22-25", "27-25"] } }),
    VIROFLAY,
  );
  assert.equal(home?.matchVenue, "home");
  assert.equal(home?.opponentName, "MARLY-LE-ROI VOLLEY-BALL");
  assert.equal(home?.dateId, "20261011");
  assert.deepEqual(home?.score, { us: 3, them: 2, sets: ["22-25", "27-25"] });

  const away = toEventFields(
    match({
      homeKey: "marly-le-roi-volley-ball",
      homeName: "MARLY-LE-ROI VOLLEY-BALL",
      awayKey: VIROFLAY,
      awayName: "USM DE VIROFLAY",
      score: { home: 3, away: 0, sets: ["25-13"], forfeit: "away" },
    }),
    VIROFLAY,
  );
  assert.equal(away?.matchVenue, "away");
  assert.deepEqual(away?.score, { us: 0, them: 3, sets: ["13-25"], forfeit: "us" });

  assert.equal(toEventFields(match({ homeKey: "autre", awayKey: "autre-2" }), VIROFLAY), null);
  assert.equal(toEventFields(match({ date: null }), VIROFLAY), null);
});

test("planTeamSync crée les nouveaux matchs avec un id déterministe", () => {
  const plan = planTeamSync({ provider: "ffvb", teamId: "t1", teamKey: VIROFLAY, matches: [match()], existing: new Map() });
  assert.equal(plan.creates.length, 1);
  assert.equal(plan.creates[0].eventId, "ffvb_t1_1MBA005");
  assert.equal(federationEventId("ffvb", "t1", "1MB/A 5"), "ffvb_t1_1MBA5");
});

test("planTeamSync : rien à faire, report, salle, score", () => {
  const base = match();
  const id = federationEventId("ffvb", "t1", base.code);

  const same = planTeamSync({
    provider: "ffvb",
    teamId: "t1", teamKey: VIROFLAY, matches: [base], existing: new Map([[id, existingFrom(base)]]),
  });
  assert.equal(same.unchanged, 1);
  assert.equal(same.updates.length, 0);

  const moved = planTeamSync({
    provider: "ffvb",
    teamId: "t1",
    teamKey: VIROFLAY,
    matches: [match({ date: "2026-10-12", time: "18:00", venue: "AUTRE GYMNASE" })],
    existing: new Map([[id, existingFrom(base)]]),
  });
  assert.deepEqual(moved.updates[0].patch, {
    dateIso: "2026-10-12",
    dateId: "20261012",
    startTime: "18:00",
    location: "AUTRE GYMNASE",
  });

  const scored = planTeamSync({
    provider: "ffvb",
    teamId: "t1",
    teamKey: VIROFLAY,
    matches: [match({ venue: null, score: { home: 3, away: 1, sets: ["25-20"] } })],
    existing: new Map([[id, existingFrom(base)]]),
  });
  assert.deepEqual(scored.updates[0].patch, { score: { us: 3, them: 1, sets: ["25-20"] } });
});

test("planTeamSync propose un restore pour un annulé modifié, signale les disparus", () => {
  const base = match();
  const id = federationEventId("ffvb", "t1", base.code);
  const plan = planTeamSync({
    provider: "ffvb",
    teamId: "t1",
    teamKey: VIROFLAY,
    matches: [match({ date: "2026-12-01" })],
    existing: new Map([
      [id, existingFrom(base, { canceled: true })],
      ["ffvb_t1_OLD", existingFrom(base)],
    ]),
  });
  assert.equal(plan.updates.length, 0);
  assert.equal(plan.pendingRestores.length, 1);
  assert.equal(plan.pendingRestores[0].eventId, id);
  assert.equal(plan.pendingRestores[0].patch.dateId, "20261201");
  assert.equal(plan.unchanged, 0);
  assert.deepEqual(plan.missing, ["ffvb_t1_OLD"]);
});

test("planTeamSync laisse un annulé sans changement en unchanged", () => {
  const base = match();
  const id = federationEventId("ffvb", "t1", base.code);
  const plan = planTeamSync({
    provider: "ffvb",
    teamId: "t1",
    teamKey: VIROFLAY,
    matches: [base],
    existing: new Map([[id, existingFrom(base, { canceled: true })]]),
  });
  assert.equal(plan.pendingRestores.length, 0);
  assert.equal(plan.unchanged, 1);
  assert.deepEqual(plan.clearedPendings, []);
});

test("planTeamSync ne repropose pas un restore déjà proposé (même empreinte)", () => {
  const base = match();
  const id = federationEventId("ffvb", "t1", base.code);
  const moved = match({ date: "2026-12-01" });
  const first = planTeamSync({
    provider: "ffvb",
    teamId: "t1",
    teamKey: VIROFLAY,
    matches: [moved],
    existing: new Map([[id, existingFrom(base, { canceled: true })]]),
  });
  const fingerprint = first.pendingRestores[0].fingerprint;
  assert.equal(fingerprint, federationPatchFingerprint(first.pendingRestores[0].patch));

  const again = planTeamSync({
    provider: "ffvb",
    teamId: "t1",
    teamKey: VIROFLAY,
    matches: [moved],
    existing: new Map([
      [id, existingFrom(base, { canceled: true, pendingFingerprint: fingerprint })],
    ]),
  });
  assert.equal(again.pendingRestores.length, 0);
  assert.equal(again.unchanged, 1);
  assert.deepEqual(again.clearedPendings, []);

  // La fédé bouge encore : nouvelle proposition, nouvelle empreinte.
  const movedAgain = planTeamSync({
    provider: "ffvb",
    teamId: "t1",
    teamKey: VIROFLAY,
    matches: [match({ date: "2026-12-08" })],
    existing: new Map([
      [id, existingFrom(base, { canceled: true, pendingFingerprint: fingerprint })],
    ]),
  });
  assert.equal(movedAgain.pendingRestores.length, 1);
  assert.notEqual(movedAgain.pendingRestores[0].fingerprint, fingerprint);
});

test("planTeamSync ne propose pas de rétablir un annulé pour un score seul ou un match passé", () => {
  const base = match();
  const id = federationEventId("ffvb", "t1", base.code);
  const fields = toEventFields(base, VIROFLAY)!;
  // Seul le score diffère (match joué) : rien à proposer.
  const scored = planTeamSync({
    provider: "ffvb",
    teamId: "t1",
    teamKey: VIROFLAY,
    matches: [match({ score: { home: 3, away: 1, sets: ["25-20"] } })],
    existing: new Map([[id, existingFrom(base, { canceled: true })]]),
  });
  assert.equal(scored.pendingRestores.length, 0);
  assert.equal(scored.unchanged, 1);

  const dayAfter = String(Number(fields.dateId) + 1);
  const past = planTeamSync({
    provider: "ffvb",
    teamId: "t1",
    teamKey: VIROFLAY,
    matches: [match({ time: "21:00" })],
    existing: new Map([
      [id, existingFrom(base, { canceled: true, pendingFingerprint: "abc" })],
    ]),
    todayDateId: dayAfter,
  });
  assert.equal(past.pendingRestores.length, 0);
  // Proposition encore portée par l'event : effacée et close.
  assert.deepEqual(past.clearedPendings, [id]);
});

test("isScoreOnlyPatch et isPastMatch", () => {
  assert.equal(isScoreOnlyPatch({ score: { us: 3, them: 1, sets: [] } }), true);
  assert.equal(
    isScoreOnlyPatch({ score: { us: 3, them: 1, sets: [] }, startTime: "20:00" }),
    false,
  );
  assert.equal(isScoreOnlyPatch({}), false);
  assert.equal(isPastMatch("20261201", "20261203", "20261204"), true);
  // Reporté à une date future côté fédé : pas passé.
  assert.equal(isPastMatch("20261201", "20261210", "20261204"), false);
  assert.equal(isPastMatch("20261201", "20261203", undefined), false);
});

test("planTeamSync efface une proposition périmée (fédé revenue, match rétabli)", () => {
  const base = match();
  const id = federationEventId("ffvb", "t1", base.code);
  const reverted = planTeamSync({
    provider: "ffvb",
    teamId: "t1",
    teamKey: VIROFLAY,
    matches: [base],
    existing: new Map([
      [id, existingFrom(base, { canceled: true, pendingFingerprint: "abc" })],
    ]),
  });
  assert.deepEqual(reverted.clearedPendings, [id]);
  assert.equal(reverted.pendingRestores.length, 0);

  const restored = planTeamSync({
    provider: "ffvb",
    teamId: "t1",
    teamKey: VIROFLAY,
    matches: [match({ date: "2026-12-01" })],
    existing: new Map([[id, existingFrom(base, { pendingFingerprint: "abc" })]]),
  });
  assert.deepEqual(restored.clearedPendings, [id]);
  assert.equal(restored.updates.length, 1);
});

test("planTeamSync ne recrée pas un match importé puis supprimé par le coach", () => {
  const base = match();
  const plan = planTeamSync({
    provider: "ffvb",
    teamId: "t1",
    teamKey: VIROFLAY,
    matches: [base, match({ code: "1MBA009" })],
    existing: new Map(),
    previousMatches: [base, match({ code: "1MBA009", date: null })],
  });
  // 1MBA005 déjà importé (supprimé depuis) ; 1MBA009 vient d'être programmé.
  assert.deepEqual(plan.creates.map((create) => create.matchCode), ["1MBA009"]);
});

test("mergePoolMatches garde la salle connue", () => {
  const merged = mergePoolMatches([match({ venue: null })], [match({ venue: "GAILLON" })]);
  assert.equal(merged[0].venue, "GAILLON");
});

test("mergePoolMatches préfère l'adresse complète au nom court", () => {
  const full = "PERDREAU, 1 BIS RUE PERDREAU, 78390 BOIS D'ARCY";
  const merged = mergePoolMatches(
    [match({ venue: "PERDREAU" })],
    [match({ venue: full })],
  );
  assert.equal(merged[0].venue, full);
});

test("poolTeams suit le classement, sinon les matchs", () => {
  assert.deepEqual(poolTeams({ poolLabel: "P", standings: [], matches: [match()] }), [
    { key: "marly-le-roi-volley-ball", name: "MARLY-LE-ROI VOLLEY-BALL" },
    { key: VIROFLAY, name: "USM DE VIROFLAY" },
  ]);
});

test("isImportedFederationEvent : seulement les matchs FFVB importés de l'équipe", () => {
  const id = federationEventId("ffvb", "team1", "1MBA001");
  assert.equal(isImportedFederationEvent(id, "ffvb", "team1"), true);
  assert.equal(isImportedFederationEvent(id, undefined, "team1"), false);
  assert.equal(isImportedFederationEvent(id, "ffvb", "team2"), false);
  assert.equal(isImportedFederationEvent("manualEvent", "ffvb", "team1"), false);
});

test("importConvocation : retire les joueurs décochés et garde les coachs", () => {
  const result = importConvocation({
    playerIds: ["p1", "p2", "p3", "c1"],
    coachIds: ["c1"],
    excludedPlayerIds: ["p2", "c1", "inconnu", "p2"],
  });
  assert.deepEqual(result.teamMemberIds, ["p1", "p3", "c1"]);
  assert.deepEqual(result.excludedMemberIds, ["p2"]);
});

test("importConvocation : sans exclusion, toute l'équipe est convoquée", () => {
  const result = importConvocation({
    playerIds: ["p1", "p2"],
    coachIds: ["c1"],
    excludedPlayerIds: [],
  });
  assert.deepEqual(result.teamMemberIds, ["p1", "p2", "c1"]);
  assert.deepEqual(result.excludedMemberIds, []);
});

test("federationEventId : un préfixe par fournisseur", () => {
  assert.equal(federationEventId("ffvb", "t1", "1MB-A026"), "ffvb_t1_1MBA026");
  assert.equal(federationEventId("ffhb", "t1", "2629220"), "ffhb_t1_2629220");
});

test("isImportedFederationEvent : tout fournisseur du registre, préfixe cohérent", () => {
  assert.equal(isImportedFederationEvent("ffhb_t1_2629220", "ffhb", "t1"), true);
  assert.equal(isImportedFederationEvent("ffhb_t1_2629220", "ffvb", "t1"), false);
  assert.equal(isImportedFederationEvent("ffhb_t2_x", "ffhb", "t1"), false);
  assert.equal(isImportedFederationEvent("zzz_t1_x", "zzz", "t1"), false);
});

test("planTeamSync ffhb : match nul sans set, id ffhb_", () => {
  const plan = planTeamSync({
    provider: "ffhb",
    teamId: "t1",
    teamKey: VIROFLAY,
    matches: [match({ code: "2629220", score: { home: 28, away: 28, sets: [] } })],
    existing: new Map(),
  });
  assert.equal(plan.creates[0].eventId, "ffhb_t1_2629220");
  assert.deepEqual(plan.creates[0].fields.score, { us: 28, them: 28, sets: [] });
});

test("planTeamSync : match sans date avec événement existant -> missing, pas updates", () => {
  const base = match({ date: null, time: null });
  const id = federationEventId("ffvb", "t1", base.code);
  const plan = planTeamSync({
    provider: "ffvb",
    teamId: "t1",
    teamKey: VIROFLAY,
    matches: [base],
    existing: new Map([[id, existingFrom(match())]]),
  });
  assert.deepEqual(plan.missing, [id]);
  assert.equal(plan.updates.length, 0);
});

test("planTeamSync : re-liaison vers une autre poule", () => {
  const plan = planTeamSync({
    provider: "ffvb",
    teamId: "t1",
    teamKey: VIROFLAY,
    matches: [match({ code: "N1" }), match({ code: "N2" })],
    existing: new Map([
      ["ffvb_t1_OLD1", existingFrom(match())],
      ["ffvb_t1_OLD2", existingFrom(match())],
    ]),
    previousMatches: [],
  });
  assert.deepEqual(plan.missing.sort(), ["ffvb_t1_OLD1", "ffvb_t1_OLD2"]);
  assert.deepEqual(plan.creates.map((c) => c.matchCode), ["N1", "N2"]);
});

test("poolTeams : data.teams prioritaire", () => {
  const teams = [{ key: "a", name: "A", externalIds: { x: "1" } }];
  assert.deepEqual(poolTeams({ poolLabel: "P", standings: [], matches: [match()], teams }), teams);
});

test("emptyOverwriteError refuse de vider des matchs existants", () => {
  assert.match(
    emptyOverwriteError({ previousMatches: 3, nextMatches: 0, previousStandings: 0, nextStandings: 0 }) ?? "",
    /aucun match/,
  );
});

test("emptyOverwriteError refuse de vider un classement existant", () => {
  assert.match(
    emptyOverwriteError({ previousMatches: 0, nextMatches: 2, previousStandings: 8, nextStandings: 0 }) ?? "",
    /classement/,
  );
});

test("emptyOverwriteError accepte une première synchro vide ou des listes non vides", () => {
  assert.equal(
    emptyOverwriteError({ previousMatches: 0, nextMatches: 0, previousStandings: 0, nextStandings: 0 }),
    null,
  );
  assert.equal(
    emptyOverwriteError({ previousMatches: 3, nextMatches: 1, previousStandings: 8, nextStandings: 8 }),
    null,
  );
});

test("federationEventId FFR : préfixe ffr_", () => {
  assert.equal(federationEventId("ffr", "t1", "1578072"), "ffr_t1_1578072");
});

test("isImportedFederationEvent accepte ffr_ et refuse un source ffhb", () => {
  assert.equal(isImportedFederationEvent("ffr_t1_1578072", "ffr", "t1"), true);
  assert.equal(isImportedFederationEvent("ffr_t1_1578072", "ffhb", "t1"), false);
});

test("planTeamSync FFR : venue null n'écrase pas un location coach", () => {
  const base = match({ code: "1578072", venue: "Stade municipal" });
  const id = federationEventId("ffr", "t1", base.code);
  const plan = planTeamSync({
    provider: "ffr",
    teamId: "t1",
    teamKey: VIROFLAY,
    matches: [match({ code: "1578072", venue: null })],
    existing: new Map([[id, existingFrom(base)]]),
  });
  assert.equal(plan.updates.length, 0);
  assert.equal(plan.unchanged, 1);
});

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

test("poolHasMatchInProgress : match du jour commencé sans score", () => {
  const today = "2026-10-11";
  assert.equal(poolHasMatchInProgress([match()], today, "15:30"), true);
  assert.equal(poolHasMatchInProgress([match()], today, "14:00"), false);
  assert.equal(poolHasMatchInProgress([match({ time: null })], today, "10:00"), true);
  assert.equal(
    poolHasMatchInProgress([match({ score: { home: 3, away: 1, sets: [] } })], today, "18:00"),
    false,
  );
  assert.equal(poolHasMatchInProgress([match()], "2026-10-12", "18:00"), false);
});
