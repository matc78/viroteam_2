import {
  Timestamp,
  deleteField,
  doc,
  getDoc,
  serverTimestamp,
  updateDoc,
  writeBatch,
} from "firebase/firestore";
import type {
  EditableEventDetails,
  EventDetailsPatch,
} from "@/lib/planning/eventDetailsEdit";
import { getAppFirestore } from "./app";
import { applyEventSeriesLifecycle } from "./callableService";
import { FederationProviders, Fields } from "./constants";
import {
  appendClubActivityToBatch,
  ClubActivityTypes,
  logClubActivity,
} from "./activityService";
import {
  dateOnly,
  eventCalendarDate,
  formatDateId,
  type ClubEventView,
  type CreateClubEventInput,
} from "./eventTypes";
import { parseEventType } from "./eventParsing";
import { eventsCollection } from "./eventQueries";

/** Construit les dates de récurrence hebdomadaire (max 52). */
function buildRecurrenceDates(
  startDate: Date,
  recurrenceEndDate?: Date | null,
): Date[] {
  const start = dateOnly(startDate);
  if (!recurrenceEndDate) return [start];
  const end = dateOnly(recurrenceEndDate);
  if (end.getTime() < start.getTime()) return [start];

  const dates: Date[] = [];
  const cursor = new Date(start);
  while (cursor.getTime() <= end.getTime() && dates.length < 52) {
    dates.push(dateOnly(cursor));
    cursor.setDate(cursor.getDate() + 7);
  }
  return dates.length > 0 ? dates : [start];
}

/**
 * Crée un ou plusieurs événements club (récurrence hebdo optionnelle).
 * Retourne le nombre d'événements créés.
 */
export async function createClubEvent(
  input: CreateClubEventInput,
): Promise<number> {
  const dates = buildRecurrenceDates(
    input.startDate,
    input.recurrenceEndDate,
  );
  const eventsCol = eventsCollection(input.clubId);
  const batch = writeBatch(getAppFirestore());
  const seriesId = dates.length > 1 ? doc(eventsCol).id : null;
  const excludedMemberIds = [
    ...new Set((input.excludedMemberIds ?? []).filter(Boolean)),
  ];
  const excludedSet = new Set(excludedMemberIds);
  const teamMemberIds = input.teamMemberIds.filter(
    (id) => !excludedSet.has(id),
  );

  for (const day of dates) {
    const eventRef = doc(eventsCol);
    const payload: Record<string, unknown> = {
      [Fields.type]: input.type,
      [Fields.title]: input.title,
      [Fields.location]: input.location,
      [Fields.teamIds]: input.teamIds,
      [Fields.allTeams]: input.allTeams ?? false,
      [Fields.date]: Timestamp.fromDate(
        new Date(Date.UTC(day.getFullYear(), day.getMonth(), day.getDate())),
      ),
      [Fields.dateId]: formatDateId(day),
      [Fields.startTime]: input.startTime,
      [Fields.teamMemberIds]: teamMemberIds,
      [Fields.rsvp]: {},
      [Fields.creatorId]: input.creatorId,
      [Fields.canceled]: false,
      [Fields.createdAt]: serverTimestamp(),
    };
    if (input.endTime) payload[Fields.endTime] = input.endTime;
    if (input.meetingTime) payload[Fields.meetingTime] = input.meetingTime;
    if (input.matchVenue) payload[Fields.matchVenue] = input.matchVenue;
    if (seriesId) payload[Fields.seriesId] = seriesId;
    if (input.importantReminder) payload[Fields.importantReminder] = true;
    if (excludedMemberIds.length > 0) {
      payload[Fields.excludedMemberIds] = excludedMemberIds;
    }
    batch.set(eventRef, payload);
  }

  appendClubActivityToBatch(batch, input.clubId, {
    type: ClubActivityTypes.eventsCreated,
    actorUid: input.creatorId,
    count: dates.length,
    summary: input.title,
  });

  await batch.commit();
  return dates.length;
}

/** Champ texte rogné d'un document event, ou `null` s'il est vide. */
function trimmedStringField(
  data: Record<string, unknown>,
  field: string,
): string | null {
  const value = data[field];
  return typeof value === "string" && value.trim() ? value.trim() : null;
}

/**
 * Infos éditables d'un événement (dialog « Modifier »), lues sur le document
 * brut pour garder les heures exactes. `null` si absent ou annulé.
 */
export async function loadEditableEventDetails(
  clubId: string,
  eventId: string,
): Promise<EditableEventDetails | null> {
  const snap = await getDoc(doc(eventsCollection(clubId), eventId));
  if (!snap.exists()) return null;
  const data = snap.data() as Record<string, unknown>;
  if (data[Fields.canceled] === true) return null;
  const eventDate = eventCalendarDate(data);
  if (!eventDate) return null;
  const type = parseEventType(data[Fields.type]);
  const isMatch = type === "match";
  return {
    type,
    title: String(data[Fields.title] ?? ""),
    day: formatDateId(eventDate).replace(/^(\d{4})(\d{2})(\d{2})$/, "$1-$2-$3"),
    startTime: trimmedStringField(data, Fields.startTime) ?? "",
    endTime: isMatch ? null : (trimmedStringField(data, Fields.endTime) ?? ""),
    meetingTime: isMatch
      ? (trimmedStringField(data, Fields.meetingTime) ?? "")
      : null,
    location: String(data[Fields.location] ?? ""),
    meetingLocation: trimmedStringField(data, Fields.meetingLocation),
  };
}

/**
 * Applique un patch d'édition (champs modifiés seulement) sur un événement.
 * Le trigger push prévient les convoqués (« reporté » si date / heure de
 * début changent, sinon « modifié »).
 */
export async function updateClubEventDetails(
  clubId: string,
  eventId: string,
  patch: EventDetailsPatch,
): Promise<void> {
  const update: Record<string, unknown> = {};
  if (patch.title !== undefined) update[Fields.title] = patch.title;
  if (patch.day !== undefined) {
    const [year, month, day] = patch.day.split("-").map(Number);
    const calendarDay = new Date(year, month - 1, day);
    update[Fields.date] = Timestamp.fromDate(
      new Date(Date.UTC(year, month - 1, day)),
    );
    update[Fields.dateId] = formatDateId(calendarDay);
  }
  if (patch.startTime !== undefined) update[Fields.startTime] = patch.startTime;
  if (patch.endTime !== undefined) update[Fields.endTime] = patch.endTime;
  if (patch.meetingTime !== undefined) {
    update[Fields.meetingTime] = patch.meetingTime;
  }
  if (patch.location !== undefined) update[Fields.location] = patch.location;
  if (patch.meetingLocation !== undefined) {
    update[Fields.meetingLocation] = patch.meetingLocation ?? deleteField();
  }
  if (Object.keys(update).length === 0) return;
  await updateDoc(doc(eventsCollection(clubId), eventId), update);
}

/** Annule un événement (soft `canceled: true`) et journalise l’activité. */
export async function cancelClubEvent(params: {
  clubId: string;
  eventId: string;
  title?: string;
}): Promise<void> {
  await updateDoc(doc(eventsCollection(params.clubId), params.eventId), {
    [Fields.canceled]: true,
  });
  await logClubActivity(params.clubId, {
    type: ClubActivityTypes.eventCancelled,
    count: 1,
    summary: params.title?.trim() ?? "",
    eventId: params.eventId,
  });
}

/**
 * Annule toutes les occurrences d’une série récurrente (callable : une seule
 * push récap à l’audience, activité journalisée côté serveur).
 */
export async function cancelClubEventSeries(params: {
  clubId: string;
  seriesId: string;
  title?: string;
}): Promise<number> {
  const { count } = await applyEventSeriesLifecycle({
    ...params,
    action: "cancel",
  });
  return count;
}

/**
 * Supprime définitivement un événement manuel (jamais un import fédération).
 * Refuse côté client si `source` est renseigné.
 */
export async function deleteClubEvent(params: {
  clubId: string;
  eventId: string;
  title?: string;
  source?: string | null;
}): Promise<void> {
  if (params.source?.trim()) {
    throw new Error("federation_event_not_deletable");
  }
  const eventRef = doc(eventsCollection(params.clubId), params.eventId);
  const snap = await getDoc(eventRef);
  if (!snap.exists()) return;
  const data = snap.data() as Record<string, unknown>;
  const source =
    typeof data[Fields.source] === "string" ? String(data[Fields.source]) : "";
  if (source.trim()) {
    throw new Error("federation_event_not_deletable");
  }

  const db = getAppFirestore();
  const batch = writeBatch(db);
  batch.delete(eventRef);
  appendClubActivityToBatch(batch, params.clubId, {
    type: ClubActivityTypes.eventDeleted,
    count: 1,
    summary: params.title?.trim() ?? "",
    eventId: params.eventId,
  });
  await batch.commit();
}

/**
 * Supprime les occurrences manuelles du jour et à venir d’une série
 * récurrente (callable : une seule push récap ; les passées gardent leur
 * historique).
 */
export async function deleteClubEventSeries(params: {
  clubId: string;
  seriesId: string;
  title?: string;
}): Promise<number> {
  const { count } = await applyEventSeriesLifecycle({
    ...params,
    action: "delete",
  });
  return count;
}

/** Indique si l’événement est un import FFVB (ou autre fédération). */
export function isFederationClubEvent(
  event: Pick<ClubEventView, "source" | "isFederationSynced">,
): boolean {
  return (
    event.isFederationSynced ||
    event.source === FederationProviders.ffvb
  );
}
