import test from "node:test";
import assert from "node:assert/strict";
import { FieldValue, Timestamp } from "firebase-admin/firestore";
import { buildLockerPayload, stripUndefined } from "./lockerPayload";

test("computedAt est une sentinelle serveur (pas un objet vide)", () => {
  const payload = buildLockerPayload({ teamId: "t1" });
  assert.ok(payload.computedAt instanceof FieldValue.serverTimestamp().constructor);
  assert.equal(payload.teamId, "t1");
});

test("les sentinelles, Timestamps et Dates traversent stripUndefined inchangés", () => {
  const sentinel = FieldValue.serverTimestamp();
  const ts = Timestamp.fromMillis(1000);
  const date = new Date(0);
  const out = stripUndefined({ a: sentinel, b: ts, c: date }) as Record<string, unknown>;
  assert.equal(out.a, sentinel);
  assert.equal(out.b, ts);
  assert.equal(out.c, date);
});

test("les clés undefined sont retirées, y compris en profondeur", () => {
  const out = buildLockerPayload({ a: 1, b: undefined, c: { d: undefined, e: [{ f: undefined, g: 2 }] } });
  assert.deepEqual(Object.keys(out).sort(), ["a", "c", "computedAt"]);
  assert.deepEqual(out.c, { e: [{ g: 2 }] });
});
