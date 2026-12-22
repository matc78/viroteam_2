import test from "node:test";
import assert from "node:assert/strict";
import {
  ANDROID_CHANNEL_IDS,
  androidChannelId,
  buildMulticastMessage,
  pushGrouping,
} from "./notifications/fcmMessage";
test("pushGrouping : tag par entité (et par enfant), thread sans tag pour le chat", () => {
  assert.deepEqual(
    pushGrouping({ type: "event_modified", eventId: "e1" }),
    { tag: "event_e1", threadId: "event_e1" },
  );
  // Deux enfants convoqués : deux notifs distinctes dans le même fil.
  assert.deepEqual(
    pushGrouping({ type: "event_reminder_j2", eventId: "e1", forMemberId: "m2" }),
    { tag: "event_e1_m2", threadId: "event_e1" },
  );
  assert.deepEqual(
    pushGrouping({ type: "event_rsvp_changed", eventId: "e1", memberId: "m1" }),
    { tag: "rsvp_e1", threadId: "event_e1" },
  );
  assert.deepEqual(
    pushGrouping({
      type: "event_rsvp_changed",
      teammateDigest: "1",
      clubId: "c1",
    }),
    { tag: "teammate_rsvp_c1", threadId: "teammate_rsvp_c1" },
  );
  assert.deepEqual(
    pushGrouping({ type: "event_weekly_digest" }),
    { tag: "weekly_digest", threadId: "weekly_digest" },
  );
  assert.deepEqual(
    pushGrouping({ type: "announcement_published", announcementId: "a1" }),
    { tag: "announcement_a1", threadId: "announcements" },
  );
  assert.deepEqual(
    pushGrouping({ type: "fee_reminder", seasonId: "s1" }),
    { tag: "fees_s1", threadId: "fees_s1" },
  );
  assert.deepEqual(
    pushGrouping({ type: "chat_message", conversationId: "c1" }),
    { threadId: "chat_c1" },
  );
  assert.deepEqual(
    pushGrouping({ type: "standings_changed", poolId: "p1" }),
    { tag: "standings_p1", threadId: "standings_p1" },
  );
  assert.deepEqual(pushGrouping({ type: "inconnu" }), {});
});

test("buildMulticastMessage : canal Android, tag, collapse-id et data.tag", () => {
  const message = buildMulticastMessage({
    tokens: ["t1"],
    payload: {
      title: "Titre",
      body: "Corps",
      preferenceKey: "announcements",
      data: {
        type: "announcement_published",
        announcementId: "a1",
        webPath: "/home",
      },
    },
  });
  assert.equal(message.android?.notification?.channelId, "viro_announcements");
  assert.equal(message.android?.notification?.icon, "ic_notification");
  assert.equal(message.android?.notification?.color, "#134A7D");
  assert.equal(message.android?.notification?.tag, "announcement_a1");
  assert.equal(message.apns?.headers?.["apns-collapse-id"], "announcement_a1");
  assert.equal(message.apns?.payload?.aps.threadId, "announcements");
  assert.equal(message.data?.tag, "announcement_a1");
  assert.equal(message.data?.title, "Titre");
  assert.equal(message.webpush?.fcmOptions?.link, "/home");

  const chat = buildMulticastMessage({
    tokens: ["t1"],
    payload: {
      title: "T",
      body: "B",
      preferenceKey: "chat",
      data: { type: "chat_message", conversationId: "c1" },
    },
  });
  assert.equal(chat.android?.notification?.channelId, "viro_chat");
  assert.equal(chat.android?.notification?.tag, undefined);
  assert.equal(chat.apns?.headers, undefined);
  assert.equal(chat.data?.tag, undefined);
});

test("androidChannelId : chaque clé de préférence a un canal connu de l'app", () => {
  const appChannels = new Set([
    "viro_events",
    "viro_announcements",
    "viro_chat",
    "viro_fees",
    "viro_rsvp",
    "viro_standings",
  ]);
  for (const key of Object.keys(ANDROID_CHANNEL_IDS) as Array<keyof typeof ANDROID_CHANNEL_IDS>) {
    assert.ok(appChannels.has(androidChannelId(key)), key);
  }
  assert.equal(androidChannelId("weeklyDigest"), "viro_events");
});
