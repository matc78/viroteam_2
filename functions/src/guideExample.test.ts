import test from "node:test";
import assert from "node:assert/strict";
import { isGuideExampleEvent } from "./guideExample";

test("isGuideExampleEvent reconnaît l'événement d'exemple du guide", () => {
  assert.equal(isGuideExampleEvent({ guideExample: true }), true);
});

test("isGuideExampleEvent ignore les événements ordinaires ou mal typés", () => {
  assert.equal(isGuideExampleEvent({}), false);
  assert.equal(isGuideExampleEvent(undefined), false);
  assert.equal(isGuideExampleEvent({ guideExample: "true" }), false);
  assert.equal(isGuideExampleEvent({ guideExample: false }), false);
});

test("parseLockerEvent écarte l'événement d'exemple du guide", async () => {
  const { parseLockerEvent } = await import("./locker/lockerParse");
  const base = { type: "match", date: new Date("2026-12-20T00:00:00Z") };
  assert.notEqual(parseLockerEvent("e1", base), null);
  assert.equal(parseLockerEvent("e2", { ...base, guideExample: true }), null);
});

test("isStaleGuideExample : exemple de plus de 24 h ou sans date à purger", async () => {
  const { isStaleGuideExample } = await import("./guideExample");
  const { Timestamp } = await import("firebase-admin/firestore");
  const now = Date.parse("2026-12-21T12:00:00Z");
  const hours = (h: number) => Timestamp.fromMillis(now - h * 3600 * 1000);
  assert.equal(isStaleGuideExample({ guideExample: true, createdAt: hours(25) }, now), true);
  assert.equal(isStaleGuideExample({ guideExample: true, createdAt: hours(1) }, now), false);
  assert.equal(isStaleGuideExample({ guideExample: true }, now), true);
  assert.equal(isStaleGuideExample({ createdAt: hours(25) }, now), false);
});
