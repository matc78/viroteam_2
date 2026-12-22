import test from "node:test";
import assert from "node:assert/strict";
import {
  canSendManualPush,
  filterUidsByPreference,
  parseNotificationPreferences,
} from "./notifications/prefs";
import {
  DEFAULT_NOTIFICATION_PREFERENCES,
  MANUAL_PUSH_COOLDOWN_MS,
} from "./notifications/types";
test("prefs : défauts, compat legacy, filtres et rate limit", () => {
  assert.deepEqual(parseNotificationPreferences(undefined), {
    events: true,
    announcements: true,
    fees: true,
    rsvp: true,
    chat: true,
    weeklyDigest: true,
    rsvpTeammates: false,
    standings: true,
    standingsClub: false,
    coachSummaryTiming: "eve",
  });
  assert.equal(
    parseNotificationPreferences({ coachSummaryTiming: "day" }).coachSummaryTiming,
    "day",
  );
  assert.equal(
    parseNotificationPreferences({ coachSummaryTiming: "j-1" }).coachSummaryTiming,
    "eve",
  );
  assert.equal(parseNotificationPreferences({ events: false }).events, false);
  assert.equal(parseNotificationPreferences({ events: false }).rsvp, false);
  assert.equal(parseNotificationPreferences({ rsvp: false }).rsvp, false);
  assert.equal(parseNotificationPreferences({ rsvpTeammates: true }).rsvpTeammates, true);

  const prefs = (overrides: Partial<typeof DEFAULT_NOTIFICATION_PREFERENCES>) => ({
    ...DEFAULT_NOTIFICATION_PREFERENCES,
    ...overrides,
  });
  const uidPrefs = new Map([
    ["a", prefs({})],
    ["b", prefs({ events: false })],
    ["d", prefs({ weeklyDigest: false, rsvpTeammates: true })],
  ]);
  const uids = ["a", "b", "c", "d"];
  assert.deepEqual(filterUidsByPreference({ uidPrefs, uids, key: "events" }), ["a", "c", "d"]);
  // Coéquipiers : opt-in explicite (absent = non).
  assert.deepEqual(
    filterUidsByPreference({ uidPrefs, uids, key: "rsvp", alsoRequire: "rsvpTeammates" }),
    ["d"],
  );
  // Relance du dimanche : seulement ceux qui ont coupé le récap.
  assert.deepEqual(
    filterUidsByPreference({ uidPrefs, uids, key: "events", onlyIfDisabled: "weeklyDigest" }),
    ["d"],
  );

  assert.equal(
    canSendManualPush({ lastManualPushAtMs: null, nowMs: 1000, cooldownMs: MANUAL_PUSH_COOLDOWN_MS }),
    true,
  );
  assert.equal(
    canSendManualPush({
      lastManualPushAtMs: 0,
      nowMs: MANUAL_PUSH_COOLDOWN_MS - 1,
      cooldownMs: MANUAL_PUSH_COOLDOWN_MS,
    }),
    false,
  );
  assert.equal(
    canSendManualPush({
      lastManualPushAtMs: 0,
      nowMs: MANUAL_PUSH_COOLDOWN_MS,
      cooldownMs: MANUAL_PUSH_COOLDOWN_MS,
    }),
    true,
  );
});
