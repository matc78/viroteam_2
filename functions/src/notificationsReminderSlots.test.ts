import test from "node:test";
import assert from "node:assert/strict";
import { creationReminderFlags, dayOfReminderIsEve } from "./notifications/eventChange";
import {
  eveningReminderSlots,
  morningReminderSlots,
} from "./notifications/reminderSlots";
import { audience, audienceWithMaybe } from "./notificationsTestFixtures";
test("creationReminderFlags : la push de création couvre les rappels de sa fenêtre", () => {
  assert.deepEqual(creationReminderFlags(10), []);
  assert.deepEqual(creationReminderFlags(7), ["reminderSentJ7"]);
  assert.deepEqual(creationReminderFlags(2), ["reminderSentJ7", "reminderSentJ2"]);
  assert.deepEqual(creationReminderFlags(0), [
    "reminderSentJ7",
    "reminderSentJ2",
    "reminderSentDay",
  ]);
  assert.deepEqual(creationReminderFlags(-1), []);
});

test("dayOfReminderIsEve : avant 10h00, rappel la veille", () => {
  assert.equal(dayOfReminderIsEve("9:30"), true);
  assert.equal(dayOfReminderIsEve("09:59"), true);
  assert.equal(dayOfReminderIsEve("10:00"), false);
  assert.equal(dayOfReminderIsEve("18:00"), false);
  assert.equal(dayOfReminderIsEve(undefined), false);
});

test("créneaux du soir : J-2 tous les jours (lundi/mardi compris), dimanche réservé au récap", () => {
  // Samedi 24/10 : J-2 = lundi 26, J-7 = samedi 31, veille = dimanche 25.
  const saturday = eveningReminderSlots("20261024");
  assert.deepEqual(
    saturday.map((slot) => [slot.flag, slot.dateId, slot.onlyIfDisabled]),
    [
      ["reminderSentJ2", "20261026", undefined],
      ["reminderSentJ7", "20261031", undefined],
      ["reminderSentDay", "20261025", undefined],
      ["reminderSentCoachEve", "20261025", undefined],
    ],
  );
  // Dimanche : J-2 (mardi) et J-7 couverts par le récap, sauf pour qui l'a coupé.
  const sunday = eveningReminderSlots("20261025");
  assert.equal(sunday[0]!.dateId, "20261027");
  assert.equal(sunday[0]!.onlyIfDisabled, "weeklyDigest");
  assert.equal(sunday[1]!.onlyIfDisabled, "weeklyDigest");
  assert.equal(sunday[2]!.onlyIfDisabled, undefined);

  const j7 = saturday[1]!;
  assert.equal(j7.includeEvent({ importantReminder: true }), true);
  assert.equal(j7.includeEvent({}), false);
  const eve = saturday[2]!;
  assert.equal(eve.includeEvent({ startTime: "09:00" }), true);
  assert.equal(eve.includeEvent({ startTime: "18:00" }), false);
  // Bilan coach de la veille : les events matinaux l'ont dans le rappel de la veille.
  const coachEve = saturday[3]!;
  assert.equal(coachEve.includeEvent({ startTime: "18:00" }), true);
  assert.equal(coachEve.includeEvent({ startTime: "09:00" }), false);
  const morning = morningReminderSlots("20261024")[0]!;
  assert.equal(morning.dateId, "20261024");
  assert.equal(morning.includeEvent({ startTime: "18:00" }), true);
  assert.equal(morning.includeEvent({ startTime: "09:00" }), false);
});


test("ciblage : J-2 aux sans-réponse / peut-être + bilan coach, jour J sauf les non", () => {
  const eventData = { title: "U15", type: "training", dateId: "20261026", startTime: "18:00" };
  const [j2, , eve] = eveningReminderSlots("20261024");
  const j2Targets = audienceWithMaybe.filter(
    (entry) => j2!.copyFor(eventData, entry, audienceWithMaybe, "j2") != null,
  );
  assert.deepEqual(j2Targets.map((entry) => entry.uid), [
    "u-none",
    "p-none",
    "coach",
    "u-maybe",
    "p-maybe",
  ]);
  assert.match(
    j2!.copyFor(eventData, audienceWithMaybe[3]!, audienceWithMaybe, "eve")!.title,
    /^Léo · /,
  );
  assert.match(
    j2!.copyFor(eventData, audienceWithMaybe[6]!, audienceWithMaybe, "eve")!.body,
    /peut-être/,
  );
  // Bilan J-2 seulement pour les coachs qui l'ont choisi.
  assert.equal(j2!.copyFor(eventData, audienceWithMaybe[4]!, audienceWithMaybe, "eve"), null);
  assert.equal(j2!.copyFor(eventData, audienceWithMaybe[4]!, audienceWithMaybe, "day"), null);
  const coachCopy = j2!.copyFor(eventData, audienceWithMaybe[4]!, audienceWithMaybe, "j2")!;
  assert.match(coachCopy.body, /Dans 2 jours/);
  assert.match(coachCopy.body, /1 oui/);
  assert.match(coachCopy.body, /1 peut-être/);
  assert.match(coachCopy.body, /1 sans réponse/);

  const dayTargets = audience.filter(
    (entry) => eve!.copyFor(eventData, entry, audience, "j2") != null,
  );
  assert.deepEqual(dayTargets.map((entry) => entry.uid), ["u-yes", "u-none", "p-none", "coach"]);
  // Un coach n'est pas relancé pour répondre.
  assert.doesNotMatch(eve!.copyFor(eventData, audience[4]!, audience, "j2")!.body, /répondre/);
});

test("bilan coach selon son réglage : J-2, veille ou jour J", () => {
  const coach = audience[4]!;
  const evening = { title: "U15", type: "training", dateId: "20261025", startTime: "18:00" };
  const early = { ...evening, startTime: "09:00" };
  const [, , dayEve, coachEve] = eveningReminderSlots("20261024");
  const morning = morningReminderSlots("20261025")[0]!;

  // Veille : push dédiée pour un event de 10h et plus, rien pour les autres réglages.
  assert.equal(
    coachEve!.copyFor(evening, coach, audience, "eve")!.body,
    "Demain · 18h00 · 1 oui, 1 non, 1 sans réponse",
  );
  assert.equal(coachEve!.copyFor(evening, coach, audience, "day"), null);
  assert.equal(coachEve!.copyFor(evening, coach, audience, "j2"), null);
  assert.equal(coachEve!.copyFor(evening, audience[1]!, audience, "eve"), null);
  // Event matinal : le décompte arrive avec le rappel de la veille (veille ou jour J).
  assert.match(dayEve!.copyFor(early, coach, audience, "eve")!.body, /^1 oui, 1 non/);
  assert.match(dayEve!.copyFor(early, coach, audience, "day")!.body, /^1 oui, 1 non/);
  assert.doesNotMatch(dayEve!.copyFor(early, coach, audience, "j2")!.body, /oui/);
  // Jour J le matin : décompte seulement pour le réglage « jour J ».
  assert.match(morning.copyFor(evening, coach, audience, "day")!.body, /^1 oui, 1 non/);
  assert.doesNotMatch(morning.copyFor(evening, coach, audience, "eve")!.body, /oui/);
  // Un joueur n'a jamais le décompte.
  assert.doesNotMatch(morning.copyFor(evening, audience[0]!, audience, "day")!.body, /1 oui/);
});
