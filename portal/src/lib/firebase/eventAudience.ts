import {
  arrayRemove,
  arrayUnion,
  deleteField,
  doc,
  getDocs,
  limit,
  query,
  Timestamp,
  where,
  writeBatch,
} from "firebase/firestore";
import { getAppFirestore } from "./app";
import { Fields } from "./constants";
import {
  dateOnly,
  eventCalendarDate,
  isWithinUpcomingPlanningWindow,
  type ClubEventView,
  type TeamOption,
} from "./eventTypes";
import { objectField, parseClubEvent, stringArrayField } from "./eventParsing";
import {
  eventsCollection,
  queryUpcomingRawEvents,
  queryUpcomingTeamEvents,
} from "./eventQueries";
import { loadTeamsForClub } from "./eventTeams";
import { missingAudienceIds } from "@/lib/planning/audienceSync";

/**
 * Ajoute un convoqué aux événements à venir d'une équipe
 * (aligné EventService Flutter `addAudienceToUpcomingTeamEvents`).
 * Ignore les événements où ce joueur a été retiré des convoqués
 * (`excludedMemberIds`).
 */
export async function addAudienceToUpcomingTeamEvents(params: {
  clubId: string;
  teamId: string;
  audienceId: string;
}): Promise<void> {
  const audienceId = params.audienceId.trim();
  if (!audienceId) return;

  const snap = await queryUpcomingTeamEvents(params.clubId, params.teamId);
  const db = getAppFirestore();
  let batch = writeBatch(db);
  let pending = 0;

  for (const docSnap of snap) {
    const data = docSnap.data;
    if (data[Fields.canceled] === true) continue;
    const members = Array.isArray(data[Fields.teamMemberIds])
      ? (data[Fields.teamMemberIds] as unknown[]).map(String)
      : [];
    if (members.includes(audienceId)) continue;
    if (stringArrayField(data, Fields.excludedMemberIds).includes(audienceId)) {
      continue;
    }

    batch.update(doc(eventsCollection(params.clubId), docSnap.id), {
      [Fields.teamMemberIds]: arrayUnion(audienceId),
    });
    pending += 1;
    if (pending >= 400) {
      await batch.commit();
      batch = writeBatch(db);
      pending = 0;
    }
  }
  if (pending > 0) await batch.commit();
}

/**
 * Retire un convoqué des événements à venir d'une équipe
 * (aligné EventService Flutter `removeAudienceFromUpcomingTeamEvents`).
 * Supprime aussi la clé RSVP pour éviter un statut orphelin.
 */
export async function removeAudienceFromUpcomingTeamEvents(params: {
  clubId: string;
  teamId: string;
  audienceId: string;
}): Promise<void> {
  const audienceId = params.audienceId.trim();
  if (!audienceId) return;

  const snap = await queryUpcomingTeamEvents(params.clubId, params.teamId);
  const db = getAppFirestore();
  let batch = writeBatch(db);
  let pending = 0;

  for (const docSnap of snap) {
    const data = docSnap.data;
    if (data[Fields.canceled] === true) continue;
    const members = Array.isArray(data[Fields.teamMemberIds])
      ? (data[Fields.teamMemberIds] as unknown[]).map(String)
      : [];
    const patch: Record<string, unknown> = {};
    if (members.includes(audienceId)) {
      patch[Fields.teamMemberIds] = arrayRemove(audienceId);
    }
    for (const field of [
      Fields.rsvp,
      Fields.rsvpUpdatedAt,
      Fields.rsvpFirstAt,
      Fields.seenAt,
    ]) {
      if (audienceId in objectField(data, field)) {
        patch[`${field}.${audienceId}`] = deleteField();
      }
    }
    if (Object.keys(patch).length === 0) continue;

    batch.update(doc(eventsCollection(params.clubId), docSnap.id), patch);
    pending += 1;
    if (pending >= 400) {
      await batch.commit();
      batch = writeBatch(db);
      pending = 0;
    }
  }
  if (pending > 0) await batch.commit();
}

/**
 * Aligne `teamMemberIds` des événements à venir sur les rosters joueurs actuels.
 * Ajoute les manquants (hors exclus), ne retire pas les invités manuels.
 * @returns nombre d’événements mis à jour.
 */
export async function syncUpcomingEventsAudienceFromTeams(
  clubId: string,
  teams: TeamOption[],
): Promise<number> {
  const teamById = new Map(teams.map((team) => [team.id, team]));
  const today = dateOnly(new Date());
  const eventsCol = eventsCollection(clubId);

  let raw: Array<{ id: string; data: Record<string, unknown> }>;
  try {
    const snap = await getDocs(
      query(
        eventsCol,
        where(Fields.date, ">=", Timestamp.fromDate(today)),
        limit(200),
      ),
    );
    raw = snap.docs.map((docSnap) => ({
      id: docSnap.id,
      data: docSnap.data() as Record<string, unknown>,
    }));
  } catch {
    raw = await queryUpcomingRawEvents(clubId);
  }

  const db = getAppFirestore();
  let batch = writeBatch(db);
  let pending = 0;
  let updated = 0;

  for (const { id, data } of raw) {
    if (data[Fields.canceled] === true) continue;
    const eventDate = eventCalendarDate(data);
    if (!eventDate || dateOnly(eventDate).getTime() < today.getTime()) continue;

    const eventTeamIds = Array.isArray(data[Fields.teamIds])
      ? (data[Fields.teamIds] as unknown[]).map(String)
      : [];
    if (eventTeamIds.length === 0) continue;

    const expected: string[] = [];
    for (const teamId of eventTeamIds) {
      const team = teamById.get(teamId);
      if (!team) continue;
      for (const playerId of team.playerIds) {
        if (playerId) expected.push(playerId);
      }
    }
    if (expected.length === 0) continue;

    const currentMemberIds = Array.isArray(data[Fields.teamMemberIds])
      ? (data[Fields.teamMemberIds] as unknown[]).map(String)
      : [];
    const missing = missingAudienceIds({
      currentMemberIds,
      expectedMemberIds: expected,
      excludedMemberIds: stringArrayField(data, Fields.excludedMemberIds),
    });
    if (missing.length === 0) continue;

    batch.update(doc(eventsCol, id), {
      [Fields.teamMemberIds]: arrayUnion(...missing),
    });
    pending += 1;
    updated += 1;
    if (pending >= 400) {
      await batch.commit();
      batch = writeBatch(db);
      pending = 0;
    }
  }

  if (pending > 0) await batch.commit();
  return updated;
}

/** Clubs dont les convocations à venir ont déjà été réparées cette session. */
const audienceRepairedClubIds = new Set<string>();

/**
 * Aligne les convocations à venir sur les rosters (répare les ajouts portail
 * sans sync), en arrière-plan et une seule fois par club et par session.
 * Réservé admin / coach (écriture events). Le listener temps réel des pages
 * recharge les données si des convocations ont été corrigées.
 */
export function scheduleUpcomingAudienceRepair(
  clubId: string,
  teams: TeamOption[],
): void {
  if (audienceRepairedClubIds.has(clubId)) return;
  audienceRepairedClubIds.add(clubId);
  void syncUpcomingEventsAudienceFromTeams(clubId, teams).catch((error) => {
    audienceRepairedClubIds.delete(clubId);
    console.warn("Réparation convocations", error);
  });
}

/**
 * Charge les événements à venir d'un club dans la fenêtre 14 jours.
 * `repairAudience` (admin / coach) : lance la réparation des convocations.
 */
export async function loadUpcomingEvents(
  clubId: string,
  options: { limit?: number; repairAudience?: boolean } = {},
): Promise<ClubEventView[]> {
  const [teams, rawEvents] = await Promise.all([
    loadTeamsForClub(clubId),
    queryUpcomingRawEvents(clubId),
  ]);
  if (options.repairAudience) scheduleUpcomingAudienceRepair(clubId, teams);
  const teamNameById = new Map(teams.map((team) => [team.id, team.name]));

  const parsed = rawEvents
    .map(({ id, data }) => parseClubEvent(id, data, teamNameById))
    .filter((event): event is ClubEventView => event !== null)
    .filter((event) => isWithinUpcomingPlanningWindow(new Date(event.startsAt)))
    .sort(
      (a, b) => new Date(a.startsAt).getTime() - new Date(b.startsAt).getTime(),
    );

  const maxItems = options.limit ?? parsed.length;
  return parsed.slice(0, maxItems);
}
