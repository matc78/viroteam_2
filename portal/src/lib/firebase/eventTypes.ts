import type { MemberBadge } from "@/lib/auth/permissions";
import { Fields } from "./constants";
import { toDate } from "./types";

/** Types d'événements club (aligné EventTypes Flutter). */
export type EventType = "training" | "match" | "tournament" | "meeting" | "other";

/** Fenêtre planning à venir — alignée EventService Flutter. */
export const UPCOMING_PLANNING_HORIZON_DAYS = 14;

/** Limite d'aperçu sur la home dashboard. */
export const HOME_PREVIEW_EVENT_LIMIT = 6;

/** Vue événement pour le portail admin. */
export type ClubEventView = {
  id: string;
  title: string;
  type: EventType;
  startsAt: string;
  /** Fin estimée (endTime Firestore, sinon début + 75 min). */
  endsAt: string;
  /** Heure de début saisie (`startTime`) ; sinon `startsAt` est minuit. */
  startTimeSet?: boolean;
  /** Heure de fin saisie (`endTime`) ; sinon `endsAt` est estimée. */
  endTimeSet?: boolean;
  dateId: string;
  location: string;
  teamIds: string[];
  teamLabels: string[];
  /** Audience RSVP / joueurs convoqués. */
  teamMemberIds: string[];
  /** Joueurs retirés des convoqués (invisibles pour eux, jamais réintégrés par la synchro). */
  excludedMemberIds: string[];
  /** Série récurrente (un doc par occurrence), sinon null. */
  seriesId: string | null;
  /** « Tout le club » : événement spécial (avec `teamIds` vide). */
  allTeams?: boolean;
  /** Provenance fédération (`ffvb`), sinon null pour un event manuel. */
  source: string | null;
  /** True si l’événement vient d’un import fédération (pas de hard delete UI). */
  isFederationSynced: boolean;
  /** Map memberId → yes | maybe | no. */
  rsvpByMemberId: Record<string, string>;
  rsvpYes: number;
  rsvpNo: number;
  rsvpPending: number;
  rsvpTotal: number;
};

/** Alias conservé pour la home dashboard. */
export type UpcomingEvent = ClubEventView;

export type TeamOption = {
  id: string;
  name: string;
  category: string;
  /** Identifiants roster joueurs (pour `teamMemberIds` à la création). */
  playerIds: string[];
  coachIds: string[];
  /** Sparrings (⊆ playerIds) : non convoqués par défaut aux matchs. */
  sparringIds: string[];
};

/** Sparrings d’une équipe, limités à ses joueurs (`sparringIds` ⊆ `playerIds`). */
export function parseSparringIds(raw: unknown, playerIds: string[]): string[] {
  if (!Array.isArray(raw)) return [];
  const players = new Set(playerIds);
  return [...new Set(raw.map(String))].filter((id) => players.has(id));
}

/** Membre club pour filtres planning et invités (coach / joueur / admin). */
export type PlanningPersonOption = {
  /** Id de fiche (= uid si liée) : clé des rosters et de l’audience. */
  id: string;
  name: string;
  /** Badge principal de la fiche (Admin > Entraîneur > Joueur > Membre). */
  badge: MemberBadge;
  avatarUrl: string | null;
};

/** Entrée annuaire pour la liste RSVP du popover événement. */
export type PlanningGuestDirectoryEntry = {
  name: string;
  avatarUrl: string | null;
  /** Droit `admin` sur la fiche (badge Admin des événements spéciaux). */
  isAdmin: boolean;
};

export type PlanningPageData = {
  events: ClubEventView[];
  teams: TeamOption[];
  coaches: PlanningPersonOption[];
  players: PlanningPersonOption[];
  /** Admins du club (invités « Autre », hors filtres sidebar). */
  admins: PlanningPersonOption[];
  categories: string[];
  /** Fin de saison résolue (club ou défaut 30 juin). */
  seasonEndDate: Date;
};

/** Payload de création d'événement (aligné EventService Flutter). */
export type CreateClubEventInput = {
  clubId: string;
  creatorId: string;
  type: EventType;
  title: string;
  startDate: Date;
  teamIds: string[];
  teamMemberIds: string[];
  /**
   * Joueurs retirés des convoqués (match : décochés à la création).
   * Retirés de `teamMemberIds` ; champ omis si vide.
   */
  excludedMemberIds?: string[];
  location: string;
  startTime: string;
  endTime?: string;
  meetingTime?: string;
  matchVenue?: "home" | "away";
  allTeams?: boolean;
  /** Fin de récurrence hebdomadaire (aligné Flutter, max 52 occurrences). */
  recurrenceEndDate?: Date | null;
  /** Rappel push 7 jours avant (event important : tournoi, AG…). */
  importantReminder?: boolean;
};

/** Rappel J-7 coché d'office : un tournoi ou une réunion se prépare plus tôt. */
export function importantReminderByDefault(type: EventType): boolean {
  return type === "tournament" || type === "meeting";
}

const EVENT_TYPE_LABELS: Record<EventType, string> = {
  training: "Entraînement",
  match: "Match",
  tournament: "Tournoi",
  meeting: "Réunion",
  other: "Autre",
};

/** Libellé français du type d'événement. */
export function eventTypeLabel(type: EventType): string {
  return EVENT_TYPE_LABELS[type];
}

/** Formate une date en identifiant Firestore `dateId` (YYYYMMDD). */
export function formatDateId(date: Date): string {
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, "0");
  const day = String(date.getDate()).padStart(2, "0");
  return `${year}${month}${day}`;
}

/** Date locale sans heure. */
export function dateOnly(date: Date): Date {
  return new Date(date.getFullYear(), date.getMonth(), date.getDate());
}

/**
 * Jour calendaire d'un événement (minuit local), indépendant du fuseau du
 * navigateur : `dateId` d'abord, sinon jour UTC le plus proche du timestamp
 * (écriture actuelle = minuit UTC, legacy = minuit Europe → 22h/23h UTC la veille).
 * Miroir de `ClubEvent.calendarDateFromFirestore` côté app.
 */
export function eventCalendarDate(data: Record<string, unknown>): Date | null {
  const dateId = data[Fields.dateId];
  if (typeof dateId === "string" && /^\d{8}$/.test(dateId)) {
    return new Date(
      Number(dateId.slice(0, 4)),
      Number(dateId.slice(4, 6)) - 1,
      Number(dateId.slice(6, 8)),
    );
  }
  const stored = toDate(data[Fields.date]);
  if (!stored) {
    const start = toDate(data[Fields.startTime]);
    return start ? dateOnly(start) : null;
  }
  const roundUp = stored.getUTCHours() >= 12 ? 1 : 0;
  return new Date(
    stored.getUTCFullYear(),
    stored.getUTCMonth(),
    stored.getUTCDate() + roundUp,
  );
}

/** Fusionne une date calendaire avec une heure `HH:mm`. */
export function combineDateAndTime(date: Date, time?: string | null): Date {
  const result = dateOnly(date);
  if (!time) return result;
  const match = /^(\d{1,2}):(\d{2})$/.exec(time.trim());
  if (!match) return result;
  result.setHours(Number(match[1]), Number(match[2]), 0, 0);
  return result;
}

/** Vérifie si une date est dans la fenêtre planning à venir. */
export function isWithinUpcomingPlanningWindow(
  eventDate: Date,
  clock = new Date(),
): boolean {
  const today = dateOnly(clock);
  const horizonEnd = new Date(today);
  horizonEnd.setDate(horizonEnd.getDate() + UPCOMING_PLANNING_HORIZON_DAYS);
  const day = dateOnly(eventDate);
  return day.getTime() >= today.getTime() && day.getTime() <= horizonEnd.getTime();
}
