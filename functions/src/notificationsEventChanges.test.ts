import test from "node:test";
import assert from "node:assert/strict";
import { eventModifiedDebounceMs } from "./notifications/eventModifiedNotify";
import {
  describeChanges,
  isConvocationReintegration,
  isEventContentModified,
  eventScheduleChange,
  isEventPostponedChange,
  isOnlyPushBookkeepingChange,
  listAddedTeamMemberIds,
  listModifiedEventFields,
  listRsvpStatusChanges,
} from "./notifications/eventChange";
import { RSVP_NOTIFY_DEBOUNCE_MS } from "./notifications/types";
test("regroupement « modifié » : 10 min, 2 min le jour J", () => {
  const now = new Date("2026-10-24T10:00:00Z");
  assert.equal(eventModifiedDebounceMs({ eventDateId: "20261024", now }), 2 * 60 * 1000);
  assert.equal(eventModifiedDebounceMs({ eventDateId: "", now }), 2 * 60 * 1000);
  assert.equal(eventModifiedDebounceMs({ eventDateId: "20261025", now }), 10 * 60 * 1000);
});

test("listAddedTeamMemberIds : seulement les ids nouvellement présents", () => {
  assert.deepEqual(
    listAddedTeamMemberIds(
      { teamMemberIds: ["a", "b"] },
      { teamMemberIds: ["a", "b", "c"] },
    ),
    ["c"],
  );
  assert.deepEqual(
    listAddedTeamMemberIds({ teamMemberIds: ["a"] }, { teamMemberIds: ["a"] }),
    [],
  );
  assert.deepEqual(listAddedTeamMemberIds(undefined, { teamMemberIds: ["a"] }), []);
});

test("isConvocationReintegration : un exclu quitte excludedMemberIds", () => {
  assert.equal(
    isConvocationReintegration(
      { excludedMemberIds: ["a", "b"] },
      { excludedMemberIds: ["b"] },
    ),
    true,
  );
  assert.equal(
    isConvocationReintegration(
      { excludedMemberIds: ["a"] },
      { excludedMemberIds: ["a", "b"] },
    ),
    false,
  );
  assert.equal(isConvocationReintegration({}, { teamMemberIds: ["a"] }), false);
  assert.equal(isConvocationReintegration(undefined, {}), false);
});


test("isEventPostponedChange / champs modifiés / bookkeeping", () => {
  assert.equal(
    isEventPostponedChange(
      { dateId: "20260908", startTime: "18:00" },
      { dateId: "20260909", startTime: "18:00" },
    ),
    true,
  );
  assert.deepEqual(
    eventScheduleChange(
      { dateId: "20260908", startTime: "18:00" },
      { dateId: "20260909", startTime: "18:00" },
    ),
    { dateChanged: true, timeChanged: false },
  );
  assert.deepEqual(
    eventScheduleChange(
      { dateId: "20260908", startTime: "14:30" },
      { dateId: "20260908", startTime: "16:00" },
    ),
    { dateChanged: false, timeChanged: true },
  );
  assert.deepEqual(
    eventScheduleChange(
      { dateId: "20260908", startTime: "14:30" },
      { dateId: "20260909", startTime: "16:00" },
    ),
    { dateChanged: true, timeChanged: true },
  );
  assert.equal(
    isEventPostponedChange(
      { dateId: "20260908", startTime: "18:00", title: "A" },
      { dateId: "20260908", startTime: "18:00", title: "B" },
    ),
    false,
  );
  assert.equal(
    isEventContentModified(
      { title: "A", location: "Gym" },
      { title: "B", location: "Gym" },
    ),
    true,
  );
  assert.deepEqual(
    listModifiedEventFields(
      { location: "Gym", meetingTime: "17:00", importantReminder: false },
      { location: "Salle B", meetingTime: "17:30", importantReminder: true },
    ),
    ["location", "meetingTime"],
  );
  assert.deepEqual(
    listModifiedEventFields(
      { meetingLocation: "Parking A", meetingTime: "17:00" },
      { meetingLocation: "Parking B", meetingTime: "17:00" },
    ),
    ["meetingLocation"],
  );
  assert.deepEqual(
    describeChanges(
      { location: "Salle B", meetingTime: "17:30", meetingLocation: "Parking B" },
      ["location", "meetingTime", "meetingLocation", "inconnu"],
    ),
    [
      { field: "location", value: "Salle B" },
      { field: "meetingTime", value: "17h30" },
      { field: "meetingLocation", value: "Parking B" },
    ],
  );
  assert.equal(
    isOnlyPushBookkeepingChange(
      { title: "A", reminderSentJ7: true },
      { title: "A", reminderSentJ7: false, reminderSentJ2: true, reminderSentDay: true },
    ),
    true,
  );
  assert.equal(
    isOnlyPushBookkeepingChange({ title: "A" }, { title: "A", reminderSentCoachEve: true }),
    true,
  );
  assert.equal(
    isOnlyPushBookkeepingChange(
      { title: "A", reminderSentJ7: true },
      { title: "B", reminderSentJ7: false },
    ),
    false,
  );
  assert.equal(
    isOnlyPushBookkeepingChange(
      { title: "A", rsvpNotifyDueAt: null },
      {
        title: "A",
        rsvpNotifyDueAt: { toMillis: () => 1 },
        rsvpNotifyPending: { u1: { status: "yes", version: 1 } },
        modifiedNotifyDueAt: { toMillis: () => 2 },
        modifiedNotifyPending: { fields: ["location"] },
      },
    ),
    true,
  );
  assert.equal(
    isOnlyPushBookkeepingChange(
      { title: "A", rsvp: { u1: "yes" } },
      { title: "A", rsvp: { u1: "yes" }, seenAt: { u2: { toMillis: () => 3 } } },
    ),
    true,
  );
});

test("listRsvpStatusChanges détecte les deltas (ignore les suppressions)", () => {
  assert.deepEqual(
    listRsvpStatusChanges(
      { rsvp: { a: "yes", b: "no" } },
      { rsvp: { a: "maybe", b: "no" } },
    ),
    [{ memberId: "a", status: "maybe", previousStatus: "yes" }],
  );
  assert.deepEqual(
    listRsvpStatusChanges({ rsvp: {} }, { rsvp: { a: "yes" } }),
    [{ memberId: "a", status: "yes", previousStatus: "none" }],
  );
  // Suppression de clé = nettoyage audience, pas une réponse utilisateur.
  assert.deepEqual(
    listRsvpStatusChanges({ rsvp: { a: "yes" } }, { rsvp: {} }),
    [],
  );
  assert.equal(RSVP_NOTIFY_DEBOUNCE_MS, 5 * 1000);
});
