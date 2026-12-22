import { Fields } from "./constants";
import {
  combineDateAndTime,
  eventCalendarDate,
  formatDateId,
  type ClubEventView,
  type EventType,
} from "./eventTypes";

/** Champ map d'un document event, ou `{}` s'il est absent / invalide. */
export function objectField(
  data: Record<string, unknown>,
  field: string,
): Record<string, unknown> {
  const value = data[field];
  return value && typeof value === "object"
    ? (value as Record<string, unknown>)
    : {};
}

/** Champ tableau de chaînes d'un document event, ou `[]`. */
export function stringArrayField(
  data: Record<string, unknown>,
  field: string,
): string[] {
  const value = data[field];
  return Array.isArray(value) ? value.map(String).filter(Boolean) : [];
}

export function parseEventType(raw: unknown): EventType {
  const value = String(raw ?? "other");
  if (
    value === "training" ||
    value === "match" ||
    value === "tournament" ||
    value === "meeting" ||
    value === "other"
  ) {
    return value;
  }
  return "other";
}

/**
 * Réponses v1 (`attendance`, plus écrit) : relues comme RSVP quand `rsvp`
 * n’a pas d’entrée, comme l’app (`ClubEvent.rsvpStatusForUser`). Les entrées
 * de l’ancien appel coach (`markedBy` / `markedAt`) sont ignorées.
 */
const LEGACY_ATTENDANCE_FIELD = "attendance";

function legacyRsvp(entry: unknown): string | null {
  if (entry && typeof entry === "object") {
    if ("markedBy" in entry || "markedAt" in entry) return null;
    entry = (entry as { status?: unknown }).status;
  }
  switch (entry) {
    case "present":
    case "yes":
      return "yes";
    case "maybe":
      return "maybe";
    case "absent":
    case "no":
      return "no";
    default:
      return null;
  }
}

function parseRsvpMap(data: Record<string, unknown>): Record<string, string> {
  const result: Record<string, string> = {};
  const legacyRaw = data[LEGACY_ATTENDANCE_FIELD];
  if (legacyRaw && typeof legacyRaw === "object") {
    for (const [memberId, entry] of Object.entries(
      legacyRaw as Record<string, unknown>,
    )) {
      const answer = legacyRsvp(entry);
      if (answer) result[memberId] = answer;
    }
  }
  const rsvpRaw = data[Fields.rsvp];
  if (!rsvpRaw || typeof rsvpRaw !== "object") return result;
  for (const [memberId, value] of Object.entries(
    rsvpRaw as Record<string, unknown>,
  )) {
    if (typeof value === "string" && value.trim()) {
      result[memberId] = value;
    }
  }
  return result;
}

function parseRsvpCounts(data: Record<string, unknown>): {
  rsvpYes: number;
  rsvpNo: number;
  rsvpPending: number;
  rsvpTotal: number;
  rsvpByMemberId: Record<string, string>;
} {
  const rsvp = parseRsvpMap(data);
  const values = Object.values(rsvp);
  const rsvpYes = values.filter((value) => value === "yes").length;
  const rsvpNo = values.filter((value) => value === "no").length;
  const teamMemberIds = Array.isArray(data[Fields.teamMemberIds])
    ? (data[Fields.teamMemberIds] as unknown[]).map(String)
    : [];
  const rsvpTotal =
    teamMemberIds.length > 0 ? teamMemberIds.length : values.length;
  const rsvpPending = Math.max(0, rsvpTotal - rsvpYes - rsvpNo);

  return { rsvpYes, rsvpNo, rsvpPending, rsvpTotal, rsvpByMemberId: rsvp };
}

/** Parse un document Firestore events en vue portail. */
export function parseClubEvent(
  id: string,
  data: Record<string, unknown>,
  teamNameById: Map<string, string> = new Map(),
): ClubEventView | null {
  if (data[Fields.canceled] === true) return null;
  if (data[Fields.guideExample] === true) return null;
  const eventDate = eventCalendarDate(data);
  if (!eventDate) return null;

  const teamIds = Array.isArray(data[Fields.teamIds])
    ? (data[Fields.teamIds] as unknown[]).map(String)
    : [];
  const teamLabels =
    teamIds.length > 0
      ? teamIds.map((teamId) => teamNameById.get(teamId) ?? "Équipe")
      : ["Club"];

  const { rsvpYes, rsvpNo, rsvpPending, rsvpTotal, rsvpByMemberId } =
    parseRsvpCounts(data);
  const dateId =
    typeof data[Fields.dateId] === "string" && data[Fields.dateId]
      ? String(data[Fields.dateId])
      : formatDateId(eventDate);
  const startTimeRaw = data[Fields.startTime];
  const startTime =
    typeof startTimeRaw === "string" && startTimeRaw.trim()
      ? startTimeRaw.trim()
      : null;
  const endTimeRaw = data[Fields.endTime];
  const endTime =
    typeof endTimeRaw === "string" && endTimeRaw.trim()
      ? endTimeRaw.trim()
      : null;
  const startsAtDate = combineDateAndTime(eventDate, startTime);
  const endsAtDate = endTime
    ? combineDateAndTime(eventDate, endTime)
    : new Date(startsAtDate.getTime() + 75 * 60_000);
  if (endsAtDate.getTime() <= startsAtDate.getTime()) {
    endsAtDate.setTime(startsAtDate.getTime() + 75 * 60_000);
  }

  return {
    id,
    title: String(data[Fields.title] ?? "Événement"),
    type: parseEventType(data[Fields.type]),
    startsAt: startsAtDate.toISOString(),
    startTimeSet: startTime !== null,
    endTimeSet: endTime !== null,
    endsAt: endsAtDate.toISOString(),
    dateId,
    location: String(data[Fields.location] ?? ""),
    teamIds,
    teamLabels,
    teamMemberIds: stringArrayField(data, Fields.teamMemberIds),
    excludedMemberIds: stringArrayField(data, Fields.excludedMemberIds),
    seriesId:
      typeof data[Fields.seriesId] === "string" && data[Fields.seriesId]
        ? String(data[Fields.seriesId])
        : null,
    allTeams: data[Fields.allTeams] === true,
    source:
      typeof data[Fields.source] === "string" && data[Fields.source]
        ? String(data[Fields.source])
        : null,
    isFederationSynced:
      typeof data[Fields.source] === "string" &&
      String(data[Fields.source]).trim().length > 0,
    rsvpByMemberId,
    rsvpYes,
    rsvpNo,
    rsvpPending,
    rsvpTotal,
  };
}
