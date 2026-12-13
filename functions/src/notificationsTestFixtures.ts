import type { EventAudienceEntry } from "./notifications/audience";
import type { EventPushContext } from "./notifications/copy";

/**
 * Fixtures partagées entre les fichiers de tests notifications.*
 * (importés par lib/*.test.js après build — cf. package.json > test).
 */

/** Tirage déterministe : toujours le 1er élément de la pool. */
export const firstPick = () => 0;

export const training: EventPushContext = {
  title: "U15",
  type: "training",
  dayLabel: "jeu. 23/10",
  startTime: "18h00",
  location: "Gymnase Jean Moulin",
};

export const forLeo: EventPushContext = { ...training, childFirstName: "Léo" };

export const audience: EventAudienceEntry[] = [
  { uid: "u-yes", relation: "self", memberId: "m1", rsvp: "yes" },
  { uid: "u-none", relation: "self", memberId: "m2", rsvp: "none" },
  { uid: "u-no", relation: "self", memberId: "m3", rsvp: "no" },
  { uid: "p-none", relation: "guardian", memberId: "m2", childFirstName: "Léo", rsvp: "none" },
  { uid: "coach", relation: "coach", rsvp: "none" },
];

export const audienceWithMaybe: EventAudienceEntry[] = [
  ...audience,
  { uid: "u-maybe", relation: "self", memberId: "m4", rsvp: "maybe" },
  {
    uid: "p-maybe",
    relation: "guardian",
    memberId: "m4",
    childFirstName: "Mia",
    rsvp: "maybe",
  },
];
