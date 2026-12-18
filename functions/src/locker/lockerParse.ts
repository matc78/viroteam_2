import { parisDateParts } from "../notifications/deepLinks";
import type { LockerEvent, LockerPerson, RsvpAnswer } from "./lockerTypes";

type Doc = FirebaseFirestore.DocumentData;

/** Plus grande clé de case d'une composition (miroir de `lineupMaxSlotKey` côté app). */
const LINEUP_MAX_SLOT_KEY = 15;
const MINUTE_MS = 60 * 1000;

function toDate(value: unknown): Date | null {
  if (value instanceof Date) return value;
  if (value && typeof (value as { toDate?: unknown }).toDate === "function") {
    return (value as { toDate: () => Date }).toDate();
  }
  return null;
}

/**
 * Jour calendaire d'un événement, comme `ClubEvent.calendarDateFromFirestore` :
 * `dateId` (`YYYYMMDD`) en priorité, sinon le `date` arrondi au jour UTC le
 * plus proche (minuit UTC actuel, ou minuit Paris de l'ancienne écriture).
 */
function calendarDay(data: Doc, date: Date): { y: number; m: number; d: number } {
  const dateId = data.dateId;
  if (typeof dateId === "string" && /^\d{8}$/.test(dateId)) {
    return {
      y: Number(dateId.slice(0, 4)),
      m: Number(dateId.slice(4, 6)),
      d: Number(dateId.slice(6, 8)),
    };
  }
  const day = new Date(Date.UTC(date.getUTCFullYear(), date.getUTCMonth(), date.getUTCDate()));
  if (date.getUTCHours() >= 12) day.setUTCDate(day.getUTCDate() + 1);
  return { y: day.getUTCFullYear(), m: day.getUTCMonth() + 1, d: day.getUTCDate() };
}

/** Écart (ms) de Paris par rapport à UTC à l'instant `instant`. */
function parisOffsetMs(instant: Date): number {
  const p = parisDateParts(instant);
  const asUtc = Date.UTC(p.year, p.month - 1, p.day, p.hour, p.minute);
  return asUtc - Math.floor(instant.getTime() / MINUTE_MS) * MINUTE_MS;
}

/**
 * Instant UTC correspondant à une heure locale de Paris (heure d'été gérée).
 * Heure inexistante (saut de printemps) : décalée d'une heure plus tard.
 */
export function parisLocalToDate(
  y: number,
  m: number,
  d: number,
  hour: number,
  minute: number
): Date {
  const naive = Date.UTC(y, m - 1, d, hour, minute);
  let result = naive - parisOffsetMs(new Date(naive));
  result = naive - parisOffsetMs(new Date(result));
  return new Date(result);
}

function answer(value: unknown): RsvpAnswer {
  return value === "yes" || value === "maybe" || value === "no" ? value : "none";
}

/** Miroir de `ClubEvent._rsvpFromLegacyAttendance` (appel coach ignoré). */
function legacyAnswer(entry: unknown): RsvpAnswer {
  if (entry && typeof entry === "object") {
    const map = entry as Record<string, unknown>;
    if ("markedBy" in map || "markedAt" in map) return "none";
    return legacyStatus(map.status);
  }
  return legacyStatus(entry);
}

function legacyStatus(status: unknown): RsvpAnswer {
  switch (status) {
    case "present":
    case "yes":
      return "yes";
    case "maybe":
      return "maybe";
    case "absent":
    case "no":
      return "no";
    default:
      return "none";
  }
}

function parseScore(raw: unknown): LockerEvent["score"] {
  if (!raw || typeof raw !== "object") return null;
  const map = raw as Record<string, unknown>;
  if (typeof map.us !== "number" || typeof map.them !== "number") return null;
  return {
    us: Math.trunc(map.us),
    them: Math.trunc(map.them),
    forfeitByUs: map.forfeit === "us",
    forfeitByThem: map.forfeit === "them",
  };
}

function strings(value: unknown): string[] {
  return Array.isArray(value) ? value.filter((v): v is string => typeof v === "string") : [];
}

/**
 * Lit un document `events/{id}` pour le calcul du vestiaire. `start` = jour
 * calendaire + `startTime` (heure de Paris), fin de journée sans heure.
 * Les réponses viennent de `rsvp`, à défaut de l'`attendance` v1 ; l'heure
 * de première réponse de `rsvpFirstAt`, à défaut de `rsvpUpdatedAt`.
 * Retourne `null` si la date est absente.
 */
export function parseLockerEvent(id: string, data: Doc): LockerEvent | null {
  const date = toDate(data.date);
  if (!date) return null;
  const { y, m, d } = calendarDay(data, date);
  const time = typeof data.startTime === "string" ? /^(\d{1,2}):(\d{2})$/.exec(data.startTime) : null;
  const start = time
    ? parisLocalToDate(y, m, d, Number(time[1]), Number(time[2]))
    : parisLocalToDate(y, m, d, 23, 59);

  const rsvp: Record<string, RsvpAnswer> = {};
  const legacy = data.attendance && typeof data.attendance === "object" ? data.attendance : {};
  for (const key of Object.keys(legacy)) rsvp[key] = legacyAnswer(legacy[key]);
  const direct = data.rsvp && typeof data.rsvp === "object" ? data.rsvp : {};
  for (const key of Object.keys(direct)) rsvp[key] = answer(direct[key]);

  const firstRsvpAt: Record<string, Date> = {};
  const updated = data.rsvpUpdatedAt && typeof data.rsvpUpdatedAt === "object" ? data.rsvpUpdatedAt : {};
  for (const key of Object.keys(updated)) {
    const at = toDate(updated[key]);
    if (at) firstRsvpAt[key] = at;
  }
  const first = data.rsvpFirstAt && typeof data.rsvpFirstAt === "object" ? data.rsvpFirstAt : {};
  for (const key of Object.keys(first)) {
    const at = toDate(first[key]);
    if (at) firstRsvpAt[key] = at;
  }

  return {
    id,
    type: typeof data.type === "string" ? data.type : "other",
    teamIds: strings(data.teamIds),
    teamMemberIds: strings(data.teamMemberIds),
    start,
    canceled: data.canceled === true,
    allTeams: data.allTeams === true,
    rsvp,
    createdAt: toDate(data.createdAt),
    firstRsvpAt,
    score: parseScore(data.score),
  };
}

/** Ids des membres d'une proposition de composition : `slots` (clés 1..15) + `liberoId`. */
export function lineupMemberIds(data: Doc): string[] {
  const ids: string[] = [];
  const slots = data.slots;
  if (slots && typeof slots === "object") {
    for (const key of Object.keys(slots)) {
      const zone = Number(key);
      const value = slots[key];
      if (
        Number.isInteger(zone) &&
        zone >= 1 &&
        zone <= LINEUP_MAX_SLOT_KEY &&
        typeof value === "string" &&
        value !== ""
      ) {
        ids.push(value);
      }
    }
  }
  if (typeof data.liberoId === "string" && data.liberoId !== "") ids.push(data.liberoId);
  return ids;
}

/**
 * Nom et photo d'une fiche membre : prénom + nom si l'un existe, sinon le
 * nom d'affichage (`snapshot.displayName`, puis `displayName`) ; photo =
 * `snapshot.avatarUrl`.
 */
export function parseLockerPerson(data: Doc): LockerPerson {
  const snapshot = data.snapshot && typeof data.snapshot === "object" ? data.snapshot : {};
  const first = typeof data.firstName === "string" ? data.firstName : "";
  const last = typeof data.lastName === "string" ? data.lastName : "";
  const full = `${first} ${last}`.trim();
  const fallback =
    typeof snapshot.displayName === "string"
      ? snapshot.displayName
      : typeof data.displayName === "string"
        ? data.displayName
        : "";
  const avatar = snapshot.avatarUrl;
  return {
    name: full || fallback,
    photoUrl: typeof avatar === "string" && avatar !== "" ? avatar : null,
  };
}
