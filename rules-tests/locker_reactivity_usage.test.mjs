// Vestiaire — réactivité, usage et clicker (émulateur) :
// - `events.rsvpFirstAt.{uid}` : première réponse, posée une seule fois par le
//   membre à l'heure serveur, purgée comme `rsvpUpdatedAt` par l'encadrement ;
// - `users/{uid}/usageDays/{yyyymmdd}` : compteurs du propriétaire, bornés,
//   écrits seulement avec l'opt-in ;
// - `users/{uid}.usageStatsOptIn` : callable seulement, jamais le client ;
// - `lockerClicker/{memberId}` et `lockerStats/{teamId}/clicker/records` :
//   écrits par les Functions, lus par le titulaire / l'équipe.

import { test, before, after, beforeEach } from "node:test";
import { readFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} from "@firebase/rules-unit-testing";
import {
  doc,
  getDoc,
  setDoc,
  updateDoc,
  deleteDoc,
  deleteField,
  increment,
  serverTimestamp,
  Timestamp,
} from "firebase/firestore";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const PROJECT_ID = "viroteam-locker-reactivity-test";
const CLUB = "c1";

const ADMIN = "admin1";
const COACH_A = "coachA";
const PLAYER_A = "playerA";
const PLAYER_A2 = "playerA2";
const PLAYER_B = "playerB";
const PARENT_A = "parentA";
const TEAM_MGR = "teamMgr1"; // droit manageTeams, sans équipe

const EVENT = `clubs/${CLUB}/events/evA`;
const EVENT_ANSWERED = `clubs/${CLUB}/events/evAnswered`;
const DAY = "20261216";

let testEnv;

before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: { rules: readFileSync(path.join(__dirname, "..", "firestore.rules"), "utf8") },
  });
});

after(async () => {
  await testEnv?.cleanup();
});

/** Base Firestore du compte `uid` (règles appliquées). */
function db(uid) {
  return testEnv.authenticatedContext(uid).firestore();
}

const pastTime = () => Timestamp.fromDate(new Date("2026-12-01T10:00:00Z"));
const usageDoc = (client, uid, dayId = DAY) =>
  doc(client, `users/${uid}/usageDays/${dayId}`);
const clickerDoc = (client, memberId) =>
  doc(client, `clubs/${CLUB}/lockerClicker/${memberId}`);
const recordsDoc = (client, docId) =>
  doc(client, `clubs/${CLUB}/lockerStats/${docId}/clicker/records`);

beforeEach(async () => {
  await testEnv.clearFirestore();
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    const admin = ctx.firestore();
    const member = (uid, data) =>
      setDoc(doc(admin, `clubs/${CLUB}/members/${uid}`), {
        accountUid: uid,
        status: "active",
        permissions: [],
        coachTeamIds: [],
        teamIds: [],
        ...data,
      });
    await setDoc(doc(admin, `clubs/${CLUB}`), { name: "Viro" });
    await member(ADMIN, { permissions: ["admin"] });
    await member(COACH_A, { coachTeamIds: ["teamA"], teamIds: ["teamA"] });
    await member(PLAYER_A, { teamIds: ["teamA"] });
    await member(PLAYER_A2, { teamIds: ["teamA"] });
    await member(PLAYER_B, { teamIds: ["teamB"] });
    await member(PARENT_A, {});
    await member(TEAM_MGR, { permissions: ["manageTeams"] });
    await setDoc(doc(admin, `users/${PLAYER_A}`), {
      displayName: "Joueur A",
      memberClubIds: [CLUB],
    });
    // Parent actif d'un enfant de teamA (index maintenu par les Functions).
    await setDoc(doc(admin, `users/${PARENT_A}`), {
      parentClubIds: [CLUB],
      parentTeamIds: ["teamA"],
    });
    await setDoc(doc(admin, `clubs/${CLUB}/teams/teamA`), {
      name: "Équipe A",
      playerIds: [PLAYER_A, PLAYER_A2],
      coachIds: [COACH_A],
    });
    await setDoc(doc(admin, EVENT), {
      title: "Match",
      teamIds: ["teamA"],
      teamMemberIds: [PLAYER_A, PLAYER_A2],
    });
    // PLAYER_A a déjà répondu (avec première réponse), PLAYER_A2 aussi mais
    // avant l'existence de `rsvpFirstAt` (repli `rsvpUpdatedAt`).
    await setDoc(doc(admin, EVENT_ANSWERED), {
      title: "Entraînement",
      teamIds: ["teamA"],
      teamMemberIds: [PLAYER_A, PLAYER_A2],
      rsvp: { [PLAYER_A]: "yes", [PLAYER_A2]: "maybe" },
      rsvpUpdatedAt: { [PLAYER_A]: pastTime(), [PLAYER_A2]: pastTime() },
      rsvpFirstAt: { [PLAYER_A]: pastTime() },
    });
    await setDoc(clickerDoc(admin, PLAYER_A), { best: 42, plays: 1 });
    for (const docId of ["teamA", "teamB", "_club"]) {
      await setDoc(doc(admin, `clubs/${CLUB}/lockerStats/${docId}`), { computedAt: 1 });
      await setDoc(recordsDoc(admin, docId), { entries: {} });
    }
  });
});

// ——— Première réponse (`rsvpFirstAt`) ———

test("membre pose rsvpFirstAt à request.time à sa première réponse", async () => {
  await assertSucceeds(
    updateDoc(doc(db(PLAYER_A), EVENT), {
      [`rsvp.${PLAYER_A}`]: "yes",
      [`rsvpUpdatedAt.${PLAYER_A}`]: serverTimestamp(),
      [`rsvpFirstAt.${PLAYER_A}`]: serverTimestamp(),
    }),
  );
});

test("rsvpFirstAt refusé s'il existe déjà", async () => {
  await assertFails(
    updateDoc(doc(db(PLAYER_A), EVENT_ANSWERED), {
      [`rsvp.${PLAYER_A}`]: "no",
      [`rsvpUpdatedAt.${PLAYER_A}`]: serverTimestamp(),
      [`rsvpFirstAt.${PLAYER_A}`]: serverTimestamp(),
    }),
  );
  // Changer d'avis sans toucher la première réponse reste permis.
  await assertSucceeds(
    updateDoc(doc(db(PLAYER_A), EVENT_ANSWERED), {
      [`rsvp.${PLAYER_A}`]: "no",
      [`rsvpUpdatedAt.${PLAYER_A}`]: serverTimestamp(),
    }),
  );
});

test("rsvpFirstAt refusé si une réponse antérieure existe déjà", async () => {
  await assertFails(
    updateDoc(doc(db(PLAYER_A2), EVENT_ANSWERED), {
      [`rsvp.${PLAYER_A2}`]: "yes",
      [`rsvpUpdatedAt.${PLAYER_A2}`]: serverTimestamp(),
      [`rsvpFirstAt.${PLAYER_A2}`]: serverTimestamp(),
    }),
  );
});

test("rsvpFirstAt refusé sans réponse dans la même écriture", async () => {
  await assertFails(
    updateDoc(doc(db(PLAYER_A), EVENT), {
      [`rsvpFirstAt.${PLAYER_A}`]: serverTimestamp(),
    }),
  );
});

test("rsvpFirstAt d'un autre refusé", async () => {
  await assertFails(
    updateDoc(doc(db(PLAYER_A), EVENT), {
      [`rsvp.${PLAYER_A}`]: "yes",
      [`rsvpUpdatedAt.${PLAYER_A}`]: serverTimestamp(),
      [`rsvpFirstAt.${PLAYER_A2}`]: serverTimestamp(),
    }),
  );
  // Coach (encadrement) : pas de première réponse posée pour un joueur.
  await assertFails(
    updateDoc(doc(db(COACH_A), EVENT), {
      [`rsvpFirstAt.${PLAYER_A}`]: serverTimestamp(),
    }),
  );
});

test("horodatage client arbitraire refusé", async () => {
  await assertFails(
    updateDoc(doc(db(PLAYER_A), EVENT), {
      [`rsvp.${PLAYER_A}`]: "yes",
      [`rsvpUpdatedAt.${PLAYER_A}`]: serverTimestamp(),
      [`rsvpFirstAt.${PLAYER_A}`]: pastTime(),
    }),
  );
});

test("coach retire un joueur de l'audience avec sa première réponse", async () => {
  await assertSucceeds(
    updateDoc(doc(db(COACH_A), EVENT_ANSWERED), {
      teamMemberIds: [PLAYER_A2],
      [`rsvp.${PLAYER_A}`]: deleteField(),
      [`rsvpUpdatedAt.${PLAYER_A}`]: deleteField(),
      [`rsvpFirstAt.${PLAYER_A}`]: deleteField(),
    }),
  );
});

// ——— Compteurs d'usage (`usageDays`) ———

/** Pose l'opt-in d'usage de `uid` (comme la callable `setUsageStatsOptIn`). */
async function optIn(uid) {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), `users/${uid}`), { usageStatsOptIn: true }, { merge: true });
  });
}

test("usageDays : écriture refusée sans opt-in", async () => {
  // Doc `users` sans opt-in (seed) puis opt-in explicitement retiré.
  await assertFails(setDoc(usageDoc(db(PLAYER_A), PLAYER_A), { seconds: 120, opens: 3 }));
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    const admin = ctx.firestore();
    await setDoc(doc(admin, `users/${PLAYER_A}`), { usageStatsOptIn: false }, { merge: true });
    await setDoc(usageDoc(admin, PLAYER_A), { seconds: 60, opens: 1 });
  });
  await assertFails(
    setDoc(
      usageDoc(db(PLAYER_A), PLAYER_A),
      { seconds: increment(60), opens: increment(1) },
      { merge: true },
    ),
  );
  // Compte sans doc `users` : refusé aussi.
  await assertFails(setDoc(usageDoc(db(PLAYER_B), PLAYER_B), { seconds: 10, opens: 1 }));
  // La suppression reste permise (effacement).
  await assertSucceeds(deleteDoc(usageDoc(db(PLAYER_A), PLAYER_A)));
});

test("usageDays : propriétaire écrit seconds/opens bornés", async () => {
  await optIn(PLAYER_A);
  await assertSucceeds(setDoc(usageDoc(db(PLAYER_A), PLAYER_A), { seconds: 120, opens: 3 }));
  await assertSucceeds(
    setDoc(
      usageDoc(db(PLAYER_A), PLAYER_A),
      { seconds: increment(60), opens: increment(1) },
      { merge: true },
    ),
  );
  await assertSucceeds(getDoc(usageDoc(db(PLAYER_A), PLAYER_A)));
  await assertSucceeds(deleteDoc(usageDoc(db(PLAYER_A), PLAYER_A)));
});

test("usageDays : autre compte refusé", async () => {
  await optIn(PLAYER_A);
  await assertFails(setDoc(usageDoc(db(PLAYER_B), PLAYER_A), { seconds: 10, opens: 1 }));
  await assertFails(getDoc(usageDoc(db(PLAYER_B), PLAYER_A)));
  await assertFails(getDoc(usageDoc(db(ADMIN), PLAYER_A)));
});

test("usageDays : 90000 s refusé", async () => {
  await optIn(PLAYER_A);
  await assertFails(setDoc(usageDoc(db(PLAYER_A), PLAYER_A), { seconds: 90000, opens: 1 }));
  await assertFails(setDoc(usageDoc(db(PLAYER_A), PLAYER_A), { seconds: 10, opens: 501 }));
  await assertFails(setDoc(usageDoc(db(PLAYER_A), PLAYER_A), { seconds: -1, opens: 1 }));
  await assertFails(setDoc(usageDoc(db(PLAYER_A), PLAYER_A), { seconds: 1.5, opens: 1 }));
});

test("usageDays : clé inconnue refusée", async () => {
  await optIn(PLAYER_A);
  await assertFails(
    setDoc(usageDoc(db(PLAYER_A), PLAYER_A), { seconds: 10, opens: 1, screen: "chat" }),
  );
  // Id de jour hors format `yyyymmdd`.
  await assertFails(
    setDoc(usageDoc(db(PLAYER_A), PLAYER_A, "demain"), { seconds: 10, opens: 1 }),
  );
});

// ——— Opt-in (`users/{uid}.usageStatsOptIn`) ———

test("client (même propriétaire) ne peut pas écrire usageStatsOptIn", async () => {
  await assertFails(updateDoc(doc(db(PLAYER_A), `users/${PLAYER_A}`), { usageStatsOptIn: true }));
  await assertFails(updateDoc(doc(db(PLAYER_B), `users/${PLAYER_A}`), { usageStatsOptIn: true }));
  await assertFails(
    setDoc(doc(db(PLAYER_B), `users/${PLAYER_B}`), { displayName: "B", usageStatsOptIn: true }),
  );
  // Non-régression : le reste du profil reste modifiable.
  await assertSucceeds(
    updateDoc(doc(db(PLAYER_A), `users/${PLAYER_A}`), { displayName: "Joueur A2" }),
  );
});

// ——— Clicker ———

test("lockerClicker : propriétaire lit, autre refusé, personne n'écrit", async () => {
  await assertSucceeds(getDoc(clickerDoc(db(PLAYER_A), PLAYER_A)));
  await assertFails(getDoc(clickerDoc(db(PLAYER_B), PLAYER_A)));
  await assertFails(getDoc(clickerDoc(db(ADMIN), PLAYER_A)));
  for (const uid of [PLAYER_A, ADMIN]) {
    await assertFails(setDoc(clickerDoc(db(uid), PLAYER_A), { best: 999 }));
    await assertFails(deleteDoc(clickerDoc(db(uid), PLAYER_A)));
  }
});

test("clicker/records : joueur de l'équipe lit, autre équipe refusée, personne n'écrit", async () => {
  await assertSucceeds(getDoc(recordsDoc(db(PLAYER_A), "teamA")));
  await assertSucceeds(getDoc(recordsDoc(db(PARENT_A), "teamA")));
  await assertSucceeds(getDoc(recordsDoc(db(TEAM_MGR), "teamB")));
  await assertFails(getDoc(recordsDoc(db(PLAYER_B), "teamA")));
  // Jamais sous `_club`, même pour qui voit tout le club.
  await assertFails(getDoc(recordsDoc(db(TEAM_MGR), "_club")));
  await assertFails(getDoc(recordsDoc(db(ADMIN), "_club")));
  for (const uid of [PLAYER_A, COACH_A, ADMIN]) {
    await assertFails(setDoc(recordsDoc(db(uid), "teamA"), { entries: {} }));
    await assertFails(deleteDoc(recordsDoc(db(uid), "teamA")));
  }
});
