// Stats de vestiaire (émulateur) : `clubs/{clubId}/lockerStats/{teamId}`,
// `.../{teamId}/staff/lineups` et `.../_club` sont écrits par les Functions
// (Admin SDK) et seulement lus par les clients ; le réglage `lockerSpicyTrophies`
// d'une équipe reste couvert par les règles d'équipe existantes.

import { test, before, after, beforeEach } from "node:test";
import { readFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} from "@firebase/rules-unit-testing";
import { doc, getDoc, setDoc, updateDoc, deleteDoc } from "firebase/firestore";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const PROJECT_ID = "viroteam-locker-test";
const CLUB = "c1";

const ADMIN = "admin1";
const COACH_A = "coachA";
const PLAYER_A = "playerA";
const PLAYER_B = "playerB";
const PARENT_A = "parentA";
const PLAIN = "plain1"; // membre simple : ni équipe ni droit
const TEAM_MGR = "teamMgr1"; // droit manageTeams, sans équipe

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

const lockerDoc = (client, id) => doc(client, `clubs/${CLUB}/lockerStats/${id}`);
const lineupsDoc = (client, teamId) =>
  doc(client, `clubs/${CLUB}/lockerStats/${teamId}/staff/lineups`);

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
    await member(PLAYER_B, { teamIds: ["teamB"] });
    await member(PARENT_A, {});
    await member(PLAIN, {});
    await member(TEAM_MGR, { permissions: ["manageTeams"] });
    // Parent actif d'un enfant de teamA (index maintenu par les Functions).
    await setDoc(doc(admin, `users/${PARENT_A}`), {
      parentClubIds: [CLUB],
      parentTeamIds: ["teamA"],
    });
    await setDoc(doc(admin, `clubs/${CLUB}/teams/teamA`), {
      name: "Équipe A",
      playerIds: [PLAYER_A],
      coachIds: [COACH_A],
    });
    for (const teamId of ["teamA", "teamB"]) {
      await setDoc(lockerDoc(admin, teamId), { computedAt: 1 });
      await setDoc(lineupsDoc(admin, teamId), { starts: [], bench: [] });
    }
    await setDoc(lockerDoc(admin, "_club"), { computedAt: 1 });
  });
});

test("un joueur lit lockerStats de son équipe, pas d'une autre", async () => {
  await assertSucceeds(getDoc(lockerDoc(db(PLAYER_A), "teamA")));
  await assertFails(getDoc(lockerDoc(db(PLAYER_A), "teamB")));
});

test("parent lit l'équipe de son enfant, pas une autre", async () => {
  await assertSucceeds(getDoc(lockerDoc(db(PARENT_A), "teamA")));
  await assertFails(getDoc(lockerDoc(db(PARENT_A), "teamB")));
});

test("coach lit son équipe et son staff/lineups, pas ceux d'une autre", async () => {
  await assertSucceeds(getDoc(lockerDoc(db(COACH_A), "teamA")));
  await assertSucceeds(getDoc(lineupsDoc(db(COACH_A), "teamA")));
  await assertFails(getDoc(lineupsDoc(db(COACH_A), "teamB")));
});

test("joueur et parent ne lisent jamais staff/lineups", async () => {
  await assertFails(getDoc(lineupsDoc(db(PLAYER_A), "teamA")));
  await assertFails(getDoc(lineupsDoc(db(PARENT_A), "teamA")));
});

test("admin lit staff/lineups de toutes les équipes", async () => {
  await assertSucceeds(getDoc(lineupsDoc(db(ADMIN), "teamA")));
  await assertSucceeds(getDoc(lineupsDoc(db(ADMIN), "teamB")));
});

test("membre simple refusé sur _club, gestionnaire équipes accepté", async () => {
  await assertFails(getDoc(lockerDoc(db(PLAIN), "_club")));
  await assertFails(getDoc(lockerDoc(db(PLAYER_A), "_club")));
  await assertFails(getDoc(lockerDoc(db(PARENT_A), "_club")));
  await assertSucceeds(getDoc(lockerDoc(db(TEAM_MGR), "_club")));
  await assertSucceeds(getDoc(lockerDoc(db(ADMIN), "_club")));
});

test("gestionnaire équipes lit les stats de toutes les équipes", async () => {
  await assertSucceeds(getDoc(lockerDoc(db(TEAM_MGR), "teamB")));
});

test("membre simple sans équipe refusé sur lockerStats d'équipe", async () => {
  await assertFails(getDoc(lockerDoc(db(PLAIN), "teamA")));
});

test("personne n'écrit lockerStats ni staff/lineups", async () => {
  for (const uid of [ADMIN, COACH_A, PLAYER_A, TEAM_MGR]) {
    await assertFails(setDoc(lockerDoc(db(uid), "teamA"), { computedAt: 2 }));
    await assertFails(setDoc(lockerDoc(db(uid), "_club"), { computedAt: 2 }));
    await assertFails(setDoc(lineupsDoc(db(uid), "teamA"), { starts: [] }));
    await assertFails(deleteDoc(lockerDoc(db(uid), "teamA")));
  }
});

test("coach de l'équipe et gestionnaire équipes modifient teams.lockerSpicyTrophies, joueur refusé", async () => {
  const team = (client) => doc(client, `clubs/${CLUB}/teams/teamA`);
  await assertSucceeds(updateDoc(team(db(COACH_A)), { lockerSpicyTrophies: true }));
  await assertSucceeds(updateDoc(team(db(TEAM_MGR)), { lockerSpicyTrophies: false }));
  await assertFails(updateDoc(team(db(PLAYER_A)), { lockerSpicyTrophies: true }));
});
