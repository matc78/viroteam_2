import test from "node:test";
import assert from "node:assert/strict";
import {
  announcementPublishedCopy,
  childRsvpConfirmationCopy,
  eventCanceledCopy,
  eventCreatedCopy,
  eventManualPushCopy,
  eventManualPushSentCopy,
  eventModifiedCopy,
  eventPostponedCopy,
  eventRsvpChangedCopy,
  eventTypePushLabel,
  feeReminderCopy,
  formatMemberShortName,
  formatRsvpTally,
  isRsvpPresenceFlip,
  CREATED_MATCH_ONLY_TITLE,
  CREATED_PLAYER_TITLES,
  MANUAL_PLAYER_TITLES,
  pickRandom,
  preferenceOffWarning,
  rsvpStatusLabel,
  teammateRsvpDigestCopy,
  truncatePushBody,
  weeklyDigestCopy,
} from "./notifications/copy";
import { TEAMMATE_RSVP_DIGEST_MS } from "./notifications/types";
import { firstPick, forLeo, training } from "./notificationsTestFixtures";

test("truncatePushBody tronque avec ellipse", () => {
  assert.equal(truncatePushBody("court"), "court");
  const long = "a".repeat(200);
  const out = truncatePushBody(long, 20);
  assert.equal(out.length, 20);
  assert.ok(out.endsWith("…"));
});


test("création, annulation, report, modification, push coach", () => {
  const created = eventCreatedCopy(
    { ...training, type: "match", dayLabel: "sam. 25/10" },
    { random: firstPick },
  );
  assert.equal(created.title, CREATED_PLAYER_TITLES[0]);
  assert.equal(
    created.body,
    "Match sam. 25/10 · U15 · 18h00 · Gymnase Jean Moulin. Tu viens ?",
  );
  assert.equal(eventCreatedCopy(forLeo, { random: firstPick }).title, "Convocation · Léo");
  // Dernier index de la pool match = titre réservé aux matchs.
  const matchLast = eventCreatedCopy(
    { ...training, type: "match", dayLabel: "sam. 25/10" },
    { random: () => 0.999 },
  );
  assert.equal(matchLast.title, CREATED_MATCH_ONLY_TITLE);
  assert.match(matchLast.body, /Confirme vite\.$/);
  assert.equal(
    eventCreatedCopy(training, { random: () => 0.999 }).title,
    CREATED_PLAYER_TITLES[CREATED_PLAYER_TITLES.length - 1],
  );
  assert.doesNotMatch(
    eventCreatedCopy(training, { random: () => 0.999 }).body,
    /Confirme vite/,
  );

  const canceled = eventCanceledCopy(training);
  assert.equal(canceled.title, "Annulé · Entraînement");
  assert.equal(canceled.body, "U15 · jeu. 23/10 — L’entraînement de 18h00 n’aura pas lieu.");
  assert.equal(
    eventCanceledCopy({ ...training, type: "meeting", title: "", startTime: undefined }).body,
    "jeu. 23/10 — La réunion n’aura pas lieu.",
  );

  const postponedDate = eventPostponedCopy({
    ...training,
    dayLabel: "lun. 27/10",
    dateChanged: true,
    timeChanged: false,
    previousDayLabel: "jeu. 23/10",
  });
  assert.equal(postponedDate.title, "Report · Entraînement");
  assert.equal(
    postponedDate.body,
    "U15 · Reporté au lun. 27/10 à 18h00 (au lieu de jeu. 23/10). Vérifie ta dispo.",
  );

  const postponedTime = eventPostponedCopy({
    ...training,
    startTime: "19h00",
    dateChanged: false,
    timeChanged: true,
    previousStartTime: "18h00",
  });
  assert.equal(
    postponedTime.body,
    "U15 · jeu. 23/10 — passe à 19h00 (au lieu de 18h00). Vérifie ta dispo.",
  );

  const postponedBoth = eventPostponedCopy({
    ...training,
    type: "match",
    dayLabel: "dim. 08/11",
    startTime: "16h00",
    dateChanged: true,
    timeChanged: true,
    previousDayLabel: "dim. 01/11",
    previousStartTime: "14h30",
  });
  assert.equal(postponedBoth.title, "Report · Match");
  assert.equal(
    postponedBoth.body,
    "U15 · Reporté au dim. 08/11 à 16h00 (au lieu de dim. 01/11 à 14h30). Vérifie ta dispo.",
  );

  assert.match(
    eventPostponedCopy({
      ...forLeo,
      dateChanged: false,
      timeChanged: true,
      previousStartTime: "18h00",
      startTime: "19h00",
    }).body,
    /Vérifie la dispo de Léo\.$/,
  );
  assert.equal(
    eventPostponedCopy({
      ...forLeo,
      dateChanged: true,
      timeChanged: false,
      previousDayLabel: "jeu. 23/10",
      dayLabel: "lun. 27/10",
    }).title,
    "Léo · Report",
  );

  const modified = eventModifiedCopy({
    ...training,
    changes: [
      { field: "location", value: "Salle B" },
      { field: "meetingTime", value: "17h30" },
    ],
  });
  assert.equal(modified.title, "Entraînement modifié");
  assert.equal(
    modified.body,
    "U15 · Entraînement jeu. 23/10 · Nouveau lieu : Salle B · RDV à 17h30.",
  );

  const manual = eventManualPushCopy(
    { ...training, rsvp: "none", coachFirstName: "Marc" },
    { random: firstPick },
  );
  assert.equal(manual.title, MANUAL_PLAYER_TITLES[0]);
  assert.equal(
    manual.body,
    "Signé coach Marc · Entraînement jeu. 23/10 · U15 · 18h00 · Gymnase Jean Moulin",
  );
  const manualParent = eventManualPushCopy(
    { ...forLeo, rsvp: "maybe", coachFirstName: "Marc" },
    { random: firstPick },
  );
  assert.equal(manualParent.title, "Réponds pour Léo");
  assert.doesNotMatch(manualParent.title, /Batard|neuille/i);
  assert.equal(eventManualPushSentCopy(training).title, "Notif envoyée");
});

test("pickRandom et pools manuelles exposées", () => {
  assert.equal(pickRandom(["a", "b", "c"], () => 0), "a");
  assert.equal(pickRandom(["a", "b", "c"], () => 0.99), "c");
  assert.ok(MANUAL_PLAYER_TITLES.includes("Réponds Batard !!"));
  assert.ok(MANUAL_PLAYER_TITLES.includes("Réponds, tête de neuille"));
});

test("RSVP : digest staff avec décompte, confirmation parent", () => {
  const tally = { yes: 12, no: 3, maybe: 0, none: 4 };
  assert.equal(formatRsvpTally(tally), "12 oui, 3 non, 4 sans réponse");

  const single = eventRsvpChangedCopy(
    {
      responses: [{ memberName: "Marie D.", status: "yes" }],
      ctx: training,
      tally,
    },
    { random: firstPick },
  );
  assert.equal(single.title, "Marie D. vient");
  assert.equal(single.body, "Entraînement jeu. 23/10 · U15 · 12 oui, 3 non, 4 sans réponse");

  const flip = eventRsvpChangedCopy(
    {
      responses: [
        { memberName: "Marie D.", status: "no", previousStatus: "yes" },
      ],
      ctx: training,
      tally,
    },
    { random: firstPick },
  );
  assert.equal(isRsvpPresenceFlip("yes", "no"), true);
  assert.equal(flip.title, "Marie D. a basculé");
  assert.match(flip.body, /ne vient plus/i);

  const digest = eventRsvpChangedCopy(
    {
      responses: [
        { memberName: "Marie D.", status: "yes" },
        { memberName: "Paul G.", status: "no" },
        { memberName: "Zoé R.", status: "maybe" },
      ],
      ctx: forLeo,
      tally,
    },
    { random: firstPick },
  );
  // Le digest staff ne prend jamais le prénom d'un enfant dans le titre.
  assert.equal(digest.title, "3 nouvelles réponses");
  assert.equal(digest.body, "Entraînement jeu. 23/10 · U15 · 12 oui, 3 non, 4 sans réponse");

  const teammateMulti = teammateRsvpDigestCopy(
    {
      items: [
        {
          responderMemberId: "m1",
          responderName: "Marie D.",
          eventId: "e1",
          status: "yes",
        },
        {
          responderMemberId: "m1",
          responderName: "Marie D.",
          eventId: "e2",
          status: "no",
        },
        {
          responderMemberId: "m1",
          responderName: "Marie D.",
          eventId: "e3",
          status: "maybe",
        },
      ],
    },
    { random: firstPick },
  );
  assert.equal(teammateMulti.title, "Marie D. · 3 réponses");
  assert.match(teammateMulti.body, /Marie D\. a répondu à 3 convocations/);
  assert.match(teammateMulti.body, /Jette un œil|Check le planning/);
  assert.equal(TEAMMATE_RSVP_DIGEST_MS, 2 * 60 * 1000);

  assert.equal(childRsvpConfirmationCopy({ ctx: forLeo, status: "no" }).title, "Léo · Entraînement");
  assert.equal(
    childRsvpConfirmationCopy({ ctx: forLeo, status: "no" }).body,
    "Réponse enregistrée pour Léo : Non.",
  );
  assert.equal(rsvpStatusLabel("maybe"), "Peut-être");
  assert.equal(eventTypePushLabel("Réunion"), "Réunion");
  assert.equal(formatMemberShortName({ firstName: "Matia", lastName: "Cilly" }), "Matia C.");
  assert.equal(formatMemberShortName({ displayName: "Paul DEL PERUGIA" }), "Paul D.");
  assert.equal(formatMemberShortName({}), "Un membre");
});

test("récap hebdo : rien sans event, réponses attendues sinon", () => {
  assert.equal(weeklyDigestCopy([]), null);
  const copy = weeklyDigestCopy(
    [
      { type: "training", dayLabel: "lun. 27/10", awaitingResponse: false },
      { type: "training", dayLabel: "mer. 29/10", awaitingResponse: true },
      { type: "match", dayLabel: "sam. 1/11", awaitingResponse: true },
    ],
    { random: firstPick },
  );
  assert.equal(copy?.title, "Ta semaine");
  assert.equal(
    copy?.body,
    "1 match, 2 entraînements. 2 réponses attendues (mer. 29/10, sam. 1/11). Hésite pas à checker.",
  );
  assert.equal(
    weeklyDigestCopy(
      [{ type: "meeting", dayLabel: "jeu. 30/10", awaitingResponse: false }],
      { random: firstPick },
    )?.body,
    "1 réunion. Tout est répondu, bonne semaine !",
  );
});

test("annonce et cotisation : titres courts, club dans le corps", () => {
  assert.equal(
    announcementPublishedCopy({ clubName: "VB Lyon", message: "Hello" }).title,
    "Nouvelle annonce",
  );
  assert.equal(
    announcementPublishedCopy({ clubName: "VB Lyon", message: "Hello" }).body,
    "VB Lyon · Hello",
  );
  const fee = feeReminderCopy({
    clubName: "VB Lyon",
    seasonLabel: "2026-2027",
    deadlineLabel: "30/11",
    overdue: false,
  });
  assert.equal(fee.title, "Cotisation à régler");
  assert.equal(fee.body, "VB Lyon · Saison 2026-2027 · À régler avant le 30/11.");
  assert.equal(
    feeReminderCopy({ clubName: "", seasonLabel: "", overdue: false }).body,
    "Pense à régler ta cotisation.",
  );
  assert.equal(
    feeReminderCopy({
      clubName: "X",
      seasonLabel: "S",
      deadlineLabel: "15/10",
      overdue: true,
    }).title,
    "Cotisation en retard",
  );
  assert.match(
    feeReminderCopy({ clubName: "X", seasonLabel: "S", deadlineLabel: "15/10", overdue: true }).body,
    /Date limite dépassée \(15\/10\)/,
  );
});

test("preferenceOffWarning : tutoiement sur chaque clé", () => {
  for (const key of ["events", "announcements", "fees", "rsvp", "chat", "weeklyDigest"] as const) {
    assert.match(preferenceOffWarning(key), /^Tu ne recevras plus/);
  }
  assert.match(preferenceOffWarning("weeklyDigest"), /récap/);
});
