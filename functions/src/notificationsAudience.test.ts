import test from "node:test";
import assert from "node:assert/strict";
import { tallyRsvp, type EventAudienceEntry } from "./notifications/audience";
import {
  addEventToDigests,
  type DigestRecipient,
} from "./notifications/reminderSlots";
import { audience } from "./notificationsTestFixtures";
test("récap : agrège par personne, ignore les non, un parent voit l'enfant", () => {
  const digests = new Map<string, DigestRecipient>();
  addEventToDigests({
    digests,
    clubId: "c1",
    eventData: { type: "training", dateId: "20261027" },
    entries: audience,
  });
  addEventToDigests({
    digests,
    clubId: "c2",
    eventData: { type: "match", dateId: "20261031" },
    entries: [{ uid: "u-yes", relation: "self", memberId: "x", rsvp: "none" }],
  });
  assert.equal(digests.has("u-no"), false);
  assert.equal(digests.get("u-yes")!.items.length, 2);
  assert.deepEqual([...digests.get("u-yes")!.clubIds], ["c1", "c2"]);
  assert.equal(digests.get("p-none")!.items[0]!.awaitingResponse, true);
  assert.equal(digests.get("coach")!.items[0]!.awaitingResponse, false);
});

test("tallyRsvp : une voix par joueur convoqué", () => {
  assert.deepEqual(tallyRsvp(audience), { yes: 1, no: 1, maybe: 0, none: 1 });
});

test("fiche non liée (uid null) : comptée au décompte, absente des récaps", () => {
  const withUnlinked: EventAudienceEntry[] = [
    ...audience,
    { uid: null, relation: "self", memberId: "m-kid", rsvp: "yes" },
    { uid: "p-kid", relation: "guardian", memberId: "m-kid", rsvp: "yes" },
  ];
  assert.deepEqual(tallyRsvp(withUnlinked), { yes: 2, no: 1, maybe: 0, none: 1 });
  const digests = new Map<string, DigestRecipient>();
  addEventToDigests({
    digests,
    clubId: "c1",
    eventData: { type: "training", dateId: "20261027" },
    entries: withUnlinked,
  });
  assert.equal(digests.has("m-kid"), false);
  assert.equal(digests.get("p-kid")!.items.length, 1);
});
