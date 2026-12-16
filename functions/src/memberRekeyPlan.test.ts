import test from "node:test";
import assert from "node:assert/strict";
import {
  buildEventRekeyPatch,
  buildLineupRekeyPatch,
  buildTeamRekeyPatch,
  feeIsEmpty,
  feeMoveDecision,
  mergeMemberDocs,
  rewriteParentLinks,
  REKEY_RESUME_MAX_FAILURES,
  shouldResumeRekey,
} from "./memberRekeyPlan";

test("shouldResumeRekey : hors conflit, échecs répétés et écriture récente", () => {
  const nowMs = 100 * 60 * 1000;
  const base = {
    memberId: "uid1",
    pendingFrom: "old1",
    failureCount: 0,
    feeConflictSeasonIds: [],
    lastWriteMs: 0,
    nowMs,
  };
  assert.equal(shouldResumeRekey(base), true);
  assert.equal(shouldResumeRekey({ ...base, pendingFrom: "" }), false);
  assert.equal(shouldResumeRekey({ ...base, pendingFrom: "uid1" }), false);
  assert.equal(shouldResumeRekey({ ...base, feeConflictSeasonIds: ["s1"] }), false);
  assert.equal(
    shouldResumeRekey({ ...base, failureCount: REKEY_RESUME_MAX_FAILURES }),
    false,
  );
  assert.equal(shouldResumeRekey({ ...base, lastWriteMs: nowMs - 60_000 }), false);
});

/** Timestamp Firestore minimal (seul `toMillis` est lu). */
const at = (millis: number) => ({ toMillis: () => millis });
const DELETE = "<delete>";

test("buildTeamRekeyPatch remplace dans playerIds / coachIds en dédupliquant", () => {
  assert.deepEqual(
    buildTeamRekeyPatch(
      { playerIds: ["mem-a", "uid-a", "uid-b"], coachIds: ["mem-a"] },
      "mem-a",
      "uid-a",
    ),
    { playerIds: ["uid-a", "uid-b"], coachIds: ["uid-a"] },
  );
});

test("buildTeamRekeyPatch promeut une fiche en attente en joueur", () => {
  assert.deepEqual(
    buildTeamRekeyPatch(
      { playerIds: ["uid-b"], pendingPlayerIds: ["mem-a", "pending-x"] },
      "mem-a",
      "uid-a",
    ),
    { playerIds: ["uid-b", "uid-a"], pendingPlayerIds: ["pending-x"] },
  );
});

test("buildTeamRekeyPatch re-clé aussi les sparrings", () => {
  assert.deepEqual(
    buildTeamRekeyPatch(
      { playerIds: ["mem-a", "uid-b"], sparringIds: ["mem-a"] },
      "mem-a",
      "uid-a",
    ),
    { playerIds: ["uid-a", "uid-b"], sparringIds: ["uid-a"] },
  );
});

test("buildTeamRekeyPatch est idempotent", () => {
  const team = { playerIds: ["mem-a"], coachIds: [], pendingPlayerIds: [] };
  const patch = buildTeamRekeyPatch(team, "mem-a", "uid-a");
  assert.ok(patch);
  assert.equal(buildTeamRekeyPatch({ ...team, ...patch }, "mem-a", "uid-a"), null);
});

test("buildEventRekeyPatch migre audience, exclusions, appel et seenAt", () => {
  const seen = at(5);
  const patch = buildEventRekeyPatch({
    event: {
      teamMemberIds: ["mem-a", "uid-b"],
      excludedMemberIds: ["mem-a"],
      attendance: { "mem-a": { status: "present" } },
      seenAt: { "mem-a": seen },
    },
    from: "mem-a",
    to: "uid-a",
    deleteField: DELETE,
  });
  assert.deepEqual(patch, {
    teamMemberIds: ["uid-a", "uid-b"],
    excludedMemberIds: ["uid-a"],
    "attendance.mem-a": DELETE,
    "attendance.uid-a": { status: "present" },
    "seenAt.mem-a": DELETE,
    "seenAt.uid-a": seen,
  });
});

test("buildEventRekeyPatch : le vote le plus récent gagne", () => {
  const legacyNewer = buildEventRekeyPatch({
    event: {
      rsvp: { "mem-a": "no", "uid-a": "yes" },
      rsvpUpdatedAt: { "mem-a": at(20), "uid-a": at(10) },
    },
    from: "mem-a",
    to: "uid-a",
    deleteField: DELETE,
  });
  assert.equal(legacyNewer?.["rsvp.uid-a"], "no");
  assert.equal(legacyNewer?.["rsvp.mem-a"], DELETE);

  const canonicalNewer = buildEventRekeyPatch({
    event: {
      rsvp: { "mem-a": "no", "uid-a": "yes" },
      rsvpUpdatedAt: { "mem-a": at(10), "uid-a": at(20) },
    },
    from: "mem-a",
    to: "uid-a",
    deleteField: DELETE,
  });
  assert.equal("rsvp.uid-a" in (canonicalNewer ?? {}), false);
  assert.equal(canonicalNewer?.["rsvp.mem-a"], DELETE);
});

test("buildEventRekeyPatch garde un appel déjà fait sous la clé canonique", () => {
  const patch = buildEventRekeyPatch({
    event: { attendance: { "mem-a": { status: "absent" }, "uid-a": { status: "present" } } },
    from: "mem-a",
    to: "uid-a",
    deleteField: DELETE,
  });
  assert.deepEqual(patch, { "attendance.mem-a": DELETE });
});

test("buildEventRekeyPatch sans référence à l'ancien id → null", () => {
  assert.equal(
    buildEventRekeyPatch({
      event: { teamMemberIds: ["uid-a"], rsvp: { "uid-a": "yes" } },
      from: "mem-a",
      to: "uid-a",
      deleteField: DELETE,
    }),
    null,
  );
});

test("buildLineupRekeyPatch remplace dans slots", () => {
  assert.deepEqual(
    buildLineupRekeyPatch(
      { slots: { "1": "mem-a", "2": "x" } },
      "mem-a",
      "uid-a",
    ),
    { slots: { "1": "uid-a", "2": "x" } },
  );
});

test("buildLineupRekeyPatch remplace liberoId", () => {
  assert.deepEqual(
    buildLineupRekeyPatch({ liberoId: "mem-a", slots: { "1": "x" } }, "mem-a", "uid-a"),
    { liberoId: "uid-a" },
  );
});

test("buildLineupRekeyPatch sans référence à l'ancien id → null", () => {
  assert.equal(
    buildLineupRekeyPatch(
      { slots: { "1": "uid-a", "2": "x" }, liberoId: "uid-b" },
      "mem-a",
      "uid-a",
    ),
    null,
  );
});

test("buildLineupRekeyPatch : to déjà en zone → retire la zone de from", () => {
  assert.deepEqual(
    buildLineupRekeyPatch(
      { slots: { "1": "mem-a", "2": "uid-a" } },
      "mem-a",
      "uid-a",
    ),
    { slots: { "2": "uid-a" } },
  );
});

test("buildLineupRekeyPatch : to déjà en zone → liberoId from devient null", () => {
  assert.deepEqual(
    buildLineupRekeyPatch(
      { slots: { "3": "uid-a" }, liberoId: "mem-a" },
      "mem-a",
      "uid-a",
    ),
    { liberoId: null },
  );
});

test("buildLineupRekeyPatch : slots et liberoId patchés ensemble si doublon", () => {
  assert.deepEqual(
    buildLineupRekeyPatch(
      { slots: { "1": "mem-a", "2": "uid-a" }, liberoId: "mem-a" },
      "mem-a",
      "uid-a",
    ),
    { slots: { "2": "uid-a" }, liberoId: null },
  );
});

test("buildLineupRekeyPatch : sans slots, liberoId from → to", () => {
  assert.deepEqual(
    buildLineupRekeyPatch({ liberoId: "mem-a" }, "mem-a", "uid-a"),
    { liberoId: "uid-a" },
  );
});

test("rewriteParentLinks réécrit le lien du club et garde l'actif en cas de doublon", () => {
  assert.deepEqual(
    rewriteParentLinks(
      [
        { clubId: "c1", memberId: "mem-a", relation: "parent", status: "active" },
        { clubId: "c1", memberId: "uid-a", relation: "parent", status: "pending" },
        { clubId: "c2", memberId: "mem-a", relation: "parent", status: "active" },
      ],
      "c1",
      "mem-a",
      "uid-a",
    ),
    [
      { clubId: "c2", memberId: "mem-a", relation: "parent", status: "active" },
      { clubId: "c1", memberId: "uid-a", relation: "parent", status: "active" },
    ],
  );
  assert.equal(
    rewriteParentLinks([{ clubId: "c1", memberId: "uid-a" }], "c1", "mem-a", "uid-a"),
    null,
  );
});

test("mergeMemberDocs réunit les droits et les équipes", () => {
  const merged = mergeMemberDocs(
    {
      permissions: ["viewActivity", "manageFees"],
      coachTeamIds: ["t1"],
      teamIds: ["t1"],
      firstName: "Louka",
      playerInfo: { license: "123" },
      joinedAt: at(1),
      status: "pending",
    },
    {
      permissions: ["manageTeams"],
      teamIds: ["t2"],
      firstName: "Louka-compte",
      playerInfo: {},
      joinedAt: at(9),
      status: "active",
    },
  );
  assert.deepEqual(merged.permissions, [
    "manageTeams",
    "manageFees",
    "viewFees",
    "viewActivity",
  ]);
  assert.deepEqual(merged.coachTeamIds, ["t1"]);
  assert.deepEqual(merged.teamIds, ["t1", "t2"]);
  assert.equal(merged.firstName, "Louka-compte");
  assert.deepEqual(merged.playerInfo, { license: "123" });
  assert.equal((merged.joinedAt as { toMillis: () => number }).toMillis(), 1);
  assert.equal(merged.status, "active");
});

test("feeMoveDecision couvre chaque cas", () => {
  const empty = { data: { amountPaidCents: 0, aids: [] }, paymentEventCount: 0 };
  const paid = { data: { amountPaidCents: 5000 }, paymentEventCount: 1 };
  assert.equal(feeIsEmpty(empty), true);
  assert.equal(feeIsEmpty({ data: { aids: [{ amountCents: 10 }] }, paymentEventCount: 0 }), false);
  assert.equal(feeMoveDecision(null, paid), "none");
  assert.equal(feeMoveDecision(paid, null), "move");
  assert.equal(feeMoveDecision(empty, paid), "drop-empty-source");
  assert.equal(feeMoveDecision(paid, empty), "drop-empty-target-then-move");
  assert.equal(feeMoveDecision(paid, paid), "conflict");
});

test("buildEventRekeyPatch déplace rsvpFirstAt et garde le plus ancien", () => {
  const legacyOlder = buildEventRekeyPatch({
    event: { rsvpFirstAt: { "mem-a": at(10), "uid-a": at(20) } },
    from: "mem-a",
    to: "uid-a",
    deleteField: DELETE,
  });
  assert.equal(legacyOlder?.["rsvpFirstAt.mem-a"], DELETE);
  assert.equal(legacyOlder?.["rsvpFirstAt.uid-a"] !== undefined, true);

  const canonicalOlder = buildEventRekeyPatch({
    event: { rsvpFirstAt: { "mem-a": at(20), "uid-a": at(10) } },
    from: "mem-a",
    to: "uid-a",
    deleteField: DELETE,
  });
  assert.equal(canonicalOlder?.["rsvpFirstAt.mem-a"], DELETE);
  assert.equal("rsvpFirstAt.uid-a" in (canonicalOlder ?? {}), false);

  const canonicalAbsent = buildEventRekeyPatch({
    event: { rsvpFirstAt: { "mem-a": at(20) } },
    from: "mem-a",
    to: "uid-a",
    deleteField: DELETE,
  });
  assert.equal(canonicalAbsent?.["rsvpFirstAt.uid-a"] !== undefined, true);
});
