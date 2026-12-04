import test from "node:test";
import assert from "node:assert/strict";
import { planSeriesLifecycle } from "./eventSeriesLifecycleUtils";
import { eventSeriesLifecycleCopy } from "./notifications/copy";

const TODAY = "20261204";

const occurrences = [
  { id: "past", data: { dateId: "20261127" } },
  { id: "today", data: { dateId: "20261204" } },
  { id: "next", data: { dateId: "20261211" } },
  { id: "canceled", data: { dateId: "20261218", canceled: true } },
  { id: "imported", data: { dateId: "20261225", source: "ffvb" } },
];

test("planSeriesLifecycle delete : manuelles du jour et à venir seulement", () => {
  const plan = planSeriesLifecycle({ action: "delete", occurrences, todayDateId: TODAY });
  assert.deepEqual(
    plan.targets.map((o) => o.id),
    ["today", "next", "canceled"],
  );
  // Récap : à venir encore actives, par date.
  assert.deepEqual(plan.upcoming.map((o) => o.id), ["today", "next"]);
});

test("planSeriesLifecycle cancel : toutes les non annulées, récap à venir", () => {
  const plan = planSeriesLifecycle({ action: "cancel", occurrences, todayDateId: TODAY });
  assert.deepEqual(
    plan.targets.map((o) => o.id),
    ["past", "today", "next", "imported"],
  );
  assert.deepEqual(plan.upcoming.map((o) => o.id), ["today", "next", "imported"]);
});

test("eventSeriesLifecycleCopy : récap pluriel, unitaire si une seule date", () => {
  const ctx = { title: "Seniors", type: "training", dayLabel: "jeu. 4/12", startTime: "19h00" };
  const many = eventSeriesLifecycleCopy(ctx, { action: "delete", upcomingCount: 5 });
  assert.equal(many.title, "Supprimé · Entraînement");
  assert.match(many.body, /Série retirée du planning : 5 entraînements de 19h00 à venir, à partir du jeu\. 4\/12\./);
  const one = eventSeriesLifecycleCopy(ctx, { action: "cancel", upcomingCount: 1 });
  assert.match(one.body, /n’aura pas lieu/);
});
