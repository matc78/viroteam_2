import test from "node:test";
import assert from "node:assert/strict";
import {
  addDaysToDateId,
  calendarDaysUntil,
  dateIdToDayMonthLabel,
  dateIdToIsoDate,
  dateIdToShortDayLabel,
  dateIdWeekday,
  feesDeepLink,
  formatTimeFr,
  homeDeepLink,
  latestStatusByEvent,
  memberPlanningDeepLink,
  parisDateId,
  planningDeepLink,
  planningWebPath,
  RSVP_HIGHLIGHT_MAX,
  withRsvpHighlights,
} from "./notifications/deepLinks";
test("deep links, dateId et libellés", () => {
  assert.equal(dateIdToIsoDate("20260908"), "2026-09-08");
  assert.equal(dateIdToDayMonthLabel("20261019"), "19/10");
  assert.equal(
    planningDeepLink("c1", "20260908"),
    "viroteam://planning?clubId=c1&date=2026-09-08",
  );
  assert.equal(
    planningDeepLink("c1", "20260908", { eventId: "e1", memberId: "m 1" }),
    "viroteam://planning?clubId=c1&date=2026-09-08&eventId=e1&memberId=m%201",
  );
  assert.equal(
    planningWebPath("c1", "20260908", { eventId: "e1" }),
    "/planning?clubId=c1&date=2026-09-08&eventId=e1",
  );
  assert.equal(homeDeepLink("c1"), "viroteam://home?clubId=c1");
  assert.equal(feesDeepLink("c1"), "viroteam://fees?clubId=c1");
  assert.equal(addDaysToDateId("20260908", 7), "20260915");
  assert.equal(dateIdToShortDayLabel("20261022"), "jeu. 22/10");
  assert.equal(dateIdWeekday("20261025"), 0);
  assert.equal(dateIdWeekday("20261026"), 1);
  assert.equal(formatTimeFr("18:00"), "18h00");
  assert.equal(formatTimeFr("9:30"), "9h30");
  assert.equal(formatTimeFr(""), "");
});

test("deep links RSVP : events à encadrer sur la home", () => {
  assert.equal(
    withRsvpHighlights(memberPlanningDeepLink(), "c 1", [
      { eventId: "e1", status: "yes" },
      { eventId: "e2", status: "no" },
    ]),
    "viroteam://planning?rsvpClubId=c%201&rsvpHighlights=e1%3Ayes%2Ce2%3Ano",
  );
  assert.equal(
    withRsvpHighlights(planningDeepLink("c1", "20260908", { eventId: "e1" }), "c1", [
      { eventId: "e1", status: "maybe" },
    ]),
    "viroteam://planning?clubId=c1&date=2026-09-08&eventId=e1" +
      "&rsvpClubId=c1&rsvpHighlights=e1%3Amaybe",
  );
  // Retour à « sans réponse » : rien à encadrer, lien inchangé.
  assert.equal(
    withRsvpHighlights(memberPlanningDeepLink(), "c1", [
      { eventId: "e1", status: "none" },
    ]),
    "viroteam://planning",
  );
  const many = Array.from({ length: RSVP_HIGHLIGHT_MAX + 3 }, (_, index) => ({
    eventId: `e${index}`,
    status: "yes",
  }));
  const capped = new URL(withRsvpHighlights("viroteam://planning", "c1", many));
  assert.equal(
    capped.searchParams.get("rsvpHighlights")!.split(",").length,
    RSVP_HIGHLIGHT_MAX,
  );

  assert.deepEqual(
    latestStatusByEvent([
      { eventId: "e1", status: "yes", atMs: 10 },
      { eventId: "e2", status: "maybe", atMs: 5 },
      { eventId: "e1", status: "no", atMs: 20 },
      { eventId: "e2", status: "yes", atMs: 1 },
    ]),
    [
      { eventId: "e1", status: "no" },
      { eventId: "e2", status: "maybe" },
    ],
  );
});

test("calendarDaysUntil et parisDateId", () => {
  const now = new Date("2026-09-08T12:00:00+02:00");
  assert.equal(parisDateId(now), "20260908");
  assert.equal(calendarDaysUntil({ now, eventDateId: "20260915" }), 7);
  assert.equal(calendarDaysUntil({ now, eventDateId: "20260910" }), 2);
});
