import assert from "node:assert/strict";
import test from "node:test";
import type { Firestore } from "firebase-admin/firestore";
import { standingsChangeCopy } from "../notifications/copy";
import { DEFAULT_NOTIFICATION_PREFERENCES } from "../notifications/types";
import type { PoolStandingRow } from "./federationTypes";
import {
  notifyStandingsChanges,
  notifyWithSiblings,
  planStandingsNotices,
  poolKeyOf,
  audienceKey,
  standingsMoveOf,
  standingsWebPath,
  type StandingsAudience,
  type StandingsChange,
} from "./standingsNotices";

const samePool = { previousPoolKey: "poule", poolKey: "poule" };

const change = (teamId: string, extra: Partial<StandingsChange> = {}): StandingsChange => ({
  clubId: "c1",
  teamId,
  teamName: teamId,
  teamKey: `fede-${teamId}`,
  poolKey: "poule",
  rank: { from: 4, to: 3 },
  results: null,
  ...extra,
});

const audiences = (entries: Record<string, Partial<StandingsAudience>>) =>
  new Map(
    Object.entries(entries).map(([teamId, audience]) => [
      audienceKey({ clubId: "c1", teamId }),
      { followerUids: [], adminUids: [], ...audience },
    ]),
  );

const prefs = (overrides: Partial<typeof DEFAULT_NOTIFICATION_PREFERENCES>) => ({
  ...DEFAULT_NOTIFICATION_PREFERENCES,
  ...overrides,
});

test("standingsMoveOf : seulement si l'équipe elle-même change de rang", () => {
  const next = [
    { key: "nous", rank: 3 },
    { key: "eux", rank: 1 },
  ] as PoolStandingRow[];
  const of = (previousRows: unknown[]) =>
    standingsMoveOf({ ...samePool, previousRows, nextRows: next, teamKey: "nous" });
  assert.deepEqual(of([{ key: "nous", rank: 4 }]), {
    rank: { from: 4, to: 3 },
    results: null,
  });
  // L'adversaire bouge, pas nous.
  assert.equal(of([{ key: "nous", rank: 3 }, { key: "eux", rank: 2 }]), null);
  // Non classée ou inconnue avant.
  assert.equal(of([{ key: "nous", rank: 0 }]), null);
  assert.equal(of([null]), null);
  assert.equal(of([]), null);
});

test("poolKeyOf : URL canonique, sinon fournisseur, saison et poule", () => {
  assert.equal(poolKeyOf({ federation: { url: "https://p", provider: "ffvb" } }), "https://p");
  assert.equal(
    poolKeyOf({ federation: { provider: "ffvb", season: "2026", pool: "1MB" } }),
    "ffvb|2026|1MB",
  );
});

test("un match qui fait bouger deux équipes : une seule notif par personne", () => {
  const notices = planStandingsNotices({
    changes: [change("a"), change("b", { rank: { from: 3, to: 4 } })],
    audiences: audiences({
      a: { followerUids: ["joueurA", "parent"] },
      b: { followerUids: ["joueurB", "parent"] },
    }),
    uidPrefs: new Map(),
  });
  const byUid = notices.flatMap((notice) =>
    notice.uids.map((uid) => [uid, notice.changes.map((item) => item.teamId)]),
  );
  assert.deepEqual(byUid.sort(), [
    ["joueurA", ["a"]],
    ["joueurB", ["b"]],
    ["parent", ["a", "b"]],
  ]);
});

test("même équipe fédérale liée à deux équipes du club : citée une fois", () => {
  const notices = planStandingsNotices({
    changes: [change("a", { teamKey: "x" }), change("b", { teamKey: "x" })],
    audiences: audiences({ a: { followerUids: ["u"] }, b: { followerUids: ["u"] } }),
    uidPrefs: new Map(),
  });
  assert.equal(notices.length, 1);
  assert.deepEqual(notices[0].changes.map((item) => item.teamId), ["a"]);
});

test("poules différentes : une notif par poule", () => {
  const notices = planStandingsNotices({
    changes: [change("a"), change("b", { poolKey: "autre" })],
    audiences: audiences({ a: { followerUids: ["u"] }, b: { followerUids: ["u"] } }),
    uidPrefs: new Map(),
  });
  assert.equal(notices.length, 2);
});

test("préférences : admin en opt-in, joueur qui a coupé, admin aussi joueur", () => {
  const notices = planStandingsNotices({
    changes: [change("a"), change("b")],
    audiences: audiences({
      a: {
        followerUids: ["coupe", "adminJoueur"],
        adminUids: ["admin", "adminOptIn", "adminJoueur"],
      },
      b: { adminUids: ["admin", "adminOptIn", "adminJoueur"] },
    }),
    uidPrefs: new Map([
      ["coupe", prefs({ standings: false })],
      ["adminOptIn", prefs({ standings: false, standingsClub: true })],
    ]),
  });
  assert.deepEqual(
    notices.map((n) => [n.uids, n.preferenceKey, n.changes.map((c) => c.teamId)]),
    [
      [["adminJoueur"], "standings", ["a"]],
      [["adminOptIn"], "standingsClub", ["a", "b"]],
    ],
  );
});

test("standingsMoveOf : un match de plus, avec son issue", () => {
  const row = (played: number, won: number, drawn: number, lost: number) =>
    ({ key: "nous", rank: 2, played, won, drawn, lost }) as PoolStandingRow;
  const results = (before: PoolStandingRow, after: PoolStandingRow) =>
    standingsMoveOf({ ...samePool, previousRows: [before], nextRows: [after], teamKey: "nous" });
  const base = row(3, 2, 0, 1);
  assert.deepEqual(results(base, row(4, 3, 0, 1)), {
    rank: null,
    results: { won: 1, drawn: 0, lost: 0 },
  });
  assert.deepEqual(results(base, row(4, 2, 1, 1))?.results, { won: 0, drawn: 1, lost: 0 });
  assert.deepEqual(results(base, row(4, 2, 0, 2))?.results, { won: 0, drawn: 0, lost: 1 });
  // Rien de neuf, résultat corrigé sans match de plus, ou bilan sans issue.
  assert.equal(results(base, base), null);
  assert.equal(results(base, row(3, 3, 0, 0)), null);
  assert.equal(results(base, row(4, 2, 0, 1)), null);
});

test("standingsChangeCopy : résultat et rang dans un seul message", () => {
  const won = { won: 1, drawn: 0, lost: 0 };
  const drawn = { won: 0, drawn: 1, lost: 0 };
  const lost = { won: 0, drawn: 0, lost: 1 };
  const copy = (
    rank: { from: number; to: number } | null,
    results: typeof won | null,
  ) => standingsChangeCopy([{ teamName: "Seniors 1", rank, results }]);
  assert.deepEqual(copy(null, won), {
    title: "Seniors 1 · Victoire",
    body: "Bravo pour ta victoire !!!",
  });
  assert.equal(copy(null, drawn).body, "Match nul, pff c'est nul.");
  assert.equal(
    copy(null, lost).body,
    "Dommage champion, on se prépare pour le prochain match.",
  );
  assert.deepEqual(copy({ from: 2, to: 1 }, won), {
    title: "Seniors 1 passe 1er",
    body: "Bravo pour ta victoire !!! 1 place gagnée au classement (2e avant).",
  });
  assert.equal(
    copy({ from: 1, to: 3 }, null).body,
    "2 places perdues au classement (1er avant).",
  );
  assert.equal(
    copy(null, { won: 1, drawn: 0, lost: 1 }).body,
    "2 matchs de plus au compteur : 1 victoire, 1 défaite.",
  );
  assert.equal(
    standingsChangeCopy([
      { teamName: "Seniors 1", rank: { from: 4, to: 3 }, results: won },
      { teamName: "Seniors 2", rank: null, results: lost },
    ]).body,
    "Seniors 1 gagne et passe 3e, Seniors 2 perd.",
  );
});

test("standingsMoveOf : jamais entre deux poules, ni sans poule connue", () => {
  const of = (previousPoolKey: string | null) =>
    standingsMoveOf({
      previousPoolKey,
      poolKey: "phase2",
      previousRows: [{ key: "nous", rank: 5 }],
      nextRows: [{ key: "nous", rank: 2 }] as PoolStandingRow[],
      teamKey: "nous",
    });
  assert.equal(of("phase1"), null);
  assert.equal(of(null), null);
  assert.deepEqual(of("phase2")?.rank, { from: 5, to: 2 });
});

test("standingsWebPath : l'équipe annoncée, sur la page du destinataire", () => {
  const team = { clubId: "c 1", teamId: "t1" };
  assert.equal(standingsWebPath("standings", team), "/standings?clubId=c%201&teamId=t1");
  assert.equal(
    standingsWebPath("standingsClub", team),
    "/club-standings?clubId=c%201&teamId=t1",
  );
});

/** Firestore minimal : [read] rend les données d'un document, ou lève. */
function fakeFirestore(read: (path: string) => Record<string, unknown> | undefined) {
  const tokenReads: string[] = [];
  const doc = (path: string): unknown => ({
    path,
    collection: (name: string) => collection(`${path}/${name}`),
    get: async () => {
      const data = read(path);
      return { exists: data !== undefined, data: () => data };
    },
  });
  const collection = (path: string): unknown => ({
    doc: (id: string) => doc(`${path}/${id}`),
    where: () => collection(path),
    get: async () => {
      if (path.endsWith("/fcmTokens")) tokenReads.push(path.split("/")[1]);
      read(path);
      return { docs: [] };
    },
  });
  const firestore = {
    collection,
    getAll: async (...refs: { path: string }[]) =>
      refs.map(() => ({ exists: false, data: () => undefined })),
  } as unknown as Firestore;
  return { firestore, tokenReads };
}

const clubDocs = (path: string): Record<string, unknown> | undefined => {
  if (path.endsWith("/teams/a")) return { playerIds: ["ua"] };
  if (path.endsWith("/teams/b")) return { playerIds: ["ub"] };
  const member = /\/members\/(\w+)$/.exec(path);
  return member ? { accountUid: member[1] } : {};
};

test("notifyStandingsChanges : un envoi raté n'arrête pas les suivants", async () => {
  const { firestore, tokenReads } = fakeFirestore((path) => {
    if (path === "users/ua/fcmTokens") throw new Error("tokens illisibles");
    return clubDocs(path);
  });
  await notifyStandingsChanges(firestore, [change("a"), change("b")]);
  assert.deepEqual(tokenReads, ["ua", "ub"]);
});

test("notifyStandingsChanges : une équipe illisible n'arrête pas les autres", async () => {
  let clubReads = 0;
  const { firestore, tokenReads } = fakeFirestore((path) => {
    if (path === "clubs/c1" && ++clubReads === 1) throw new Error("club illisible");
    return clubDocs(path);
  });
  await notifyStandingsChanges(firestore, [change("a"), change("b")]);
  assert.deepEqual(tokenReads, ["ub"]);
});

test("notifyWithSiblings : ensemble, malgré un échec, ou à part si trop lent", async () => {
  const run = async (
    waitMs: number,
    syncSiblings: Parameters<typeof notifyWithSiblings>[0]["syncSiblings"],
  ) => {
    const sent: string[][] = [];
    await notifyWithSiblings({
      own: change("a"),
      waitMs,
      syncSiblings,
      notify: async (changes) => {
        sent.push(changes.map((item) => item.teamId));
      },
    });
    return sent;
  };
  assert.deepEqual(await run(1000, async (found) => found(change("b"))), [["a", "b"]]);
  assert.deepEqual(
    await run(1000, async () => {
      throw new Error("requête ratée");
    }),
    [["a"]],
  );
  assert.deepEqual(
    await run(5, async (found) => {
      found(change("b"));
      await new Promise((resolve) => setTimeout(resolve, 50));
      found(change("c"));
    }),
    [["a", "b"], ["c"]],
  );
});
