import test from "node:test";
import assert from "node:assert/strict";
import {
  eventCoachSummaryCopy,
  eventDayOfReminderCopy,
  eventReminderJ2Copy,
  eventReminderJ2MaybeCopy,
  eventReminderJ7Copy,
  eventReminderJ7MaybeCopy,
  J2_NONE_BODY_ACTION,
  J2_NONE_TITLES,
} from "./notifications/copy";
import { firstPick, forLeo, training } from "./notificationsTestFixtures";
test("rappels J-7 / J-2 : titres vestiaire, équipe dans le corps", () => {
  const j7 = eventReminderJ7Copy(
    { ...training, type: "tournament", title: "Tournoi de Noël" },
    { random: firstPick },
  );
  assert.equal(j7.title, "Tournoi jeu. 23/10");
  assert.match(
    j7.body,
    /^Dans une semaine · Tournoi de Noël · Gymnase Jean Moulin\. Tu viens \? Le coach/,
  );

  const j2 = eventReminderJ2Copy(training, { random: firstPick });
  assert.equal(j2.title, J2_NONE_TITLES[0]);
  assert.equal(j2.body, `U15 · 18h00. ${J2_NONE_BODY_ACTION}`);
  assert.notEqual(j2.body, j7.body);

  // Parent : prénom + type dans le titre (jour / équipe dans le corps), ton soft.
  const j2Parent = eventReminderJ2Copy(forLeo, { random: firstPick });
  assert.equal(j2Parent.title, "Léo · Entraînement");
  assert.match(j2Parent.body, /pour Léo/);
  assert.match(j2Parent.body, /^U15 · 18h00/);
  assert.match(eventReminderJ7Copy(forLeo, { random: firstPick }).body, /Léo vient \?/);

  // Titre libre identique au type : pas de répétition dans le corps.
  assert.equal(
    eventReminderJ2Copy({ ...training, title: "Entraînement" }, { random: firstPick }).title,
    J2_NONE_TITLES[0],
  );
  assert.equal(
    eventReminderJ2Copy({ ...training, title: "Entraînement" }, { random: firstPick }).body,
    `18h00. ${J2_NONE_BODY_ACTION}`,
  );
});

test("rappel jour J : aujourd'hui / demain, RDV, relance si pas de réponse", () => {
  const today = eventDayOfReminderCopy({
    ...training,
    type: "match",
    startTime: "15h00",
    meetingTime: "14h15",
    when: "today",
    rsvp: "yes",
  });
  assert.equal(today.title, "Aujourd’hui · Match");
  assert.equal(today.body, "U15 · 15h00 · RDV 14h15 · Gymnase Jean Moulin");

  const tomorrow = eventDayOfReminderCopy(
    { ...training, when: "tomorrow", rsvp: "none" },
    { random: firstPick },
  );
  assert.equal(tomorrow.title, "Demain · Entraînement");
  assert.match(tomorrow.body, /^U15 · 18h00 · /);
  assert.match(tomorrow.body, /Hésite surtout pas à faire un choix\.$/);

  const parent = eventDayOfReminderCopy(
    { ...forLeo, when: "today", rsvp: "none" },
    { random: firstPick },
  );
  // « Aujourd’hui · Léo · Entraînement » dépasse ~26 car. → fallback.
  assert.equal(parent.title, "Léo · Entraînement");
  assert.match(parent.body, /Hésite surtout pas à faire un choix pour Léo\.$/);
});


test("copies peut-être J-7 / J-2 et bilan coach", () => {
  const maybe = eventReminderJ2MaybeCopy(training, { random: firstPick });
  assert.match(maybe.body, /peut-être|fige|flou/);
  const maybeParent = eventReminderJ2MaybeCopy(
    { ...training, childFirstName: "Mia" },
    { random: firstPick },
  );
  assert.match(maybeParent.body, /Mia/);
  assert.match(
    eventReminderJ7MaybeCopy(training, { random: firstPick }).body,
    /Dans une semaine/,
  );
  const coach = eventCoachSummaryCopy(
    {
      ...training,
      tally: { yes: 8, no: 1, maybe: 2, none: 5 },
      when: "j2",
    },
    { random: firstPick },
  );
  assert.equal(coach.title, "Entraînement jeu. 23/10");
  assert.match(coach.body, /^Dans 2 jours · 18h00 · 8 oui/);
  assert.match(coach.body, /5 sans réponse/);
  const coachEve = eventCoachSummaryCopy(
    {
      ...training,
      tally: { yes: 8, no: 1, maybe: 0, none: 0 },
      when: "eve",
    },
    { random: firstPick },
  );
  assert.equal(coachEve.body, "Demain · 18h00 · 8 oui, 1 non");
  const dayWithTally = eventDayOfReminderCopy({
    ...training,
    when: "today",
    rsvp: "yes",
    tally: { yes: 8, no: 1, maybe: 0, none: 2 },
  });
  assert.match(dayWithTally.body, /^8 oui, 1 non, 2 sans réponse · /);
  assert.doesNotMatch(dayWithTally.body, /répondre|choix/);
});
