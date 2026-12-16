import { onSchedule } from "firebase-functions/v2/scheduler";
import { FieldPath, Timestamp } from "firebase-admin/firestore";
import { db, runWithDatabase, type FirestoreDatabaseId } from "../db";
import { buildLockerPayload } from "./lockerPayload";
import { lineupMemberIds, parseLockerEvent, parseLockerPerson } from "./lockerParse";
import { computeClubLocker, type ClubLockerTeam } from "./lockerClubStats";
import { computeTeamLocker, pickOfficialLineup } from "./lockerTeamStats";
import {
  LOCKER_WINDOW_DAYS,
  type LockerEvent,
  type LockerPerson,
  type LockerTeamInput,
} from "./lockerTypes";

const REGION = "europe-west1";

/** Mêmes valeurs que `ProjectConfig` côté app. */
const LOCKER_STATS = "lockerStats";
const LOCKER_STAFF = "staff";
const LOCKER_STAFF_LINEUPS = "lineups";
const LOCKER_CLUB_DOC = "_club";

const DAY_MS = 24 * 60 * 60 * 1000;
/** Une journée de marge sur la fenêtre de 30 jours (appliquée exactement par les calculs). */
const QUERY_MARGIN_DAYS = 1;
const IN_QUERY_LIMIT = 30;
const BATCH_LIMIT = 500;
/** Clubs calculés en parallèle par la tâche nocturne. */
const CLUB_CONCURRENCY = 5;

function stringList(value: unknown): string[] {
  return Array.isArray(value) ? value.filter((v): v is string => typeof v === "string") : [];
}

/** Lit les fiches `members` des ids donnés (lots `in` de 30) → nom + photo. */
async function loadPeople(
  clubRef: FirebaseFirestore.DocumentReference,
  memberIds: string[]
): Promise<Record<string, LockerPerson>> {
  const people: Record<string, LockerPerson> = {};
  for (let i = 0; i < memberIds.length; i += IN_QUERY_LIMIT) {
    const chunk = memberIds.slice(i, i + IN_QUERY_LIMIT);
    const snap = await clubRef
      .collection("members")
      .where(FieldPath.documentId(), "in", chunk)
      .get();
    for (const doc of snap.docs) people[doc.id] = parseLockerPerson(doc.data());
  }
  return people;
}

/** Composition officielle (proposition la plus récente) d'un match pour une équipe. */
async function loadOfficialLineup(
  clubRef: FirebaseFirestore.DocumentReference,
  eventId: string,
  teamId: string
): Promise<string[] | null> {
  const snap = await clubRef
    .collection("events")
    .doc(eventId)
    .collection("matchLineups")
    .doc(teamId)
    .collection("coachProposals")
    .get();
  return pickOfficialLineup(
    snap.docs.map((doc) => {
      const updatedAt = doc.data().updatedAt;
      return {
        updatedAt: updatedAt instanceof Timestamp ? updatedAt.toDate() : null,
        memberIds: lineupMemberIds(doc.data()),
      };
    })
  );
}

/**
 * Calcule et écrit les stats de vestiaire d'un club : `lockerStats/{teamId}`,
 * `lockerStats/{teamId}/staff/lineups` et `lockerStats/_club`.
 */
export async function computeLockerStatsForClub(clubId: string, now: Date): Promise<void> {
  const clubRef = db().collection("clubs").doc(clubId);
  const since = new Date(now.getTime() - (LOCKER_WINDOW_DAYS + QUERY_MARGIN_DAYS) * DAY_MS);
  const windowStart = new Date(now.getTime() - LOCKER_WINDOW_DAYS * DAY_MS);

  // Borne haute : seuls les événements passés comptent (un jour de marge pour
  // les événements du jour sans heure, rangés par jour dans `date`).
  const until = new Date(now.getTime() + QUERY_MARGIN_DAYS * DAY_MS);
  const [eventsSnap, teamsSnap] = await Promise.all([
    clubRef
      .collection("events")
      .where("date", ">=", Timestamp.fromDate(since))
      .where("date", "<", Timestamp.fromDate(until))
      .get(),
    clubRef.collection("teams").get(),
  ]);
  const events: LockerEvent[] = [];
  for (const doc of eventsSnap.docs) {
    const event = parseLockerEvent(doc.id, doc.data());
    if (event) events.push(event);
  }

  const teamDocs = teamsSnap.docs.map((doc) => {
    const data = doc.data();
    return {
      teamId: doc.id,
      name: typeof data.name === "string" ? data.name : "",
      playerIds: stringList(data.playerIds),
      coachIds: stringList(data.coachIds),
      sparringIds: stringList(data.sparringIds),
      spicy: data.lockerSpicyTrophies === true,
    };
  });
  const playerIds = [...new Set(teamDocs.flatMap((team) => team.playerIds))];
  const people = await loadPeople(clubRef, playerIds);

  const startedMatches = events.filter(
    (e) =>
      e.type === "match" &&
      !e.canceled &&
      !e.allTeams &&
      e.start.getTime() >= windowStart.getTime() &&
      e.start.getTime() < now.getTime()
  );

  // Compositions officielles de tous les matchs de toutes les équipes, lues
  // en parallèle, rangées par équipe puis par match.
  const lineupKeys = teamDocs.flatMap((team) =>
    startedMatches
      .filter((e) => e.teamIds.includes(team.teamId))
      .map((match) => ({ teamId: team.teamId, eventId: match.id }))
  );
  const lineupResults = await Promise.all(
    lineupKeys.map(({ teamId, eventId }) => loadOfficialLineup(clubRef, eventId, teamId))
  );
  const lineupsByTeam: Record<string, Record<string, string[]>> = {};
  lineupKeys.forEach(({ teamId, eventId }, index) => {
    const lineup = lineupResults[index];
    if (!lineup) return;
    (lineupsByTeam[teamId] ??= {})[eventId] = lineup;
  });

  const clubTeams: ClubLockerTeam[] = [];
  const writes: Array<{ ref: FirebaseFirestore.DocumentReference; data: object }> = [];
  for (const team of teamDocs) {
    const input: LockerTeamInput = {
      teamId: team.teamId,
      playerIds: team.playerIds,
      coachIds: team.coachIds,
      sparringIds: team.sparringIds,
      spicy: team.spicy,
      people: Object.fromEntries(
        team.playerIds.map((id) => [id, people[id] ?? { name: "", photoUrl: null }])
      ),
    };
    const lineups = lineupsByTeam[team.teamId] ?? {};
    const { publicDoc, staffDoc } = computeTeamLocker(input, events, lineups, now);
    clubTeams.push({
      teamId: team.teamId,
      name: team.name,
      rosterSize: team.playerIds.length,
      coachIds: team.coachIds,
      publicDoc,
    });
    const teamRef = clubRef.collection(LOCKER_STATS).doc(team.teamId);
    writes.push({ ref: teamRef, data: publicDoc });
    writes.push({
      ref: teamRef.collection(LOCKER_STAFF).doc(LOCKER_STAFF_LINEUPS),
      data: staffDoc,
    });
  }

  const clubDoc = computeClubLocker(clubTeams, events, now);
  writes.push({
    ref: clubRef.collection(LOCKER_STATS).doc(LOCKER_CLUB_DOC),
    data: clubDoc,
  });

  for (let i = 0; i < writes.length; i += BATCH_LIMIT) {
    const batch = db().batch();
    for (const { ref, data } of writes.slice(i, i + BATCH_LIMIT)) {
      batch.set(ref, buildLockerPayload(data));
    }
    await batch.commit();
  }
}

/**
 * Calcule les stats de vestiaire de tous les clubs, [CLUB_CONCURRENCY] à la
 * fois ; l'échec d'un club n'arrête pas les autres.
 */
export async function computeAllLockerStats(now: Date): Promise<void> {
  const clubs = await db().collection("clubs").select().get();
  const clubIds = clubs.docs.map((club) => club.id);
  let ok = 0;
  let failed = 0;
  let next = 0;
  const worker = async (): Promise<void> => {
    while (next < clubIds.length) {
      const clubId = clubIds[next++];
      try {
        await computeLockerStatsForClub(clubId, now);
        ok += 1;
      } catch (error) {
        failed += 1;
        console.error("computeLockerStats: club en échec", { clubId, error });
      }
    }
  };
  await Promise.all(
    Array.from({ length: Math.min(CLUB_CONCURRENCY, clubIds.length) }, worker)
  );
  console.log("computeLockerStats", { ok, failed });
}

function defineLockerStatsSchedule(databaseId: FirestoreDatabaseId) {
  return onSchedule(
    {
      // Chaque nuit à 4h (Paris) : les stats portent sur 30 jours glissants.
      schedule: "0 4 * * *",
      timeZone: "Europe/Paris",
      region: REGION,
      timeoutSeconds: 540,
    },
    async () => {
      await runWithDatabase(databaseId, () => computeAllLockerStats(new Date()));
    }
  );
}

export const computeLockerStats = defineLockerStatsSchedule("v2-prod");
export const computeLockerStatsDev = defineLockerStatsSchedule("v2-dev");
