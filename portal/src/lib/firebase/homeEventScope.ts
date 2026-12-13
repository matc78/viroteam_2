import { HOME_PREVIEW_EVENT_LIMIT, type UpcomingEvent } from "./eventService";
import {
  eventTouchesTeams,
  eventVisibleToPlayer,
} from "@/lib/teams/viewerTeamScope";

function startOfDay(date: Date): Date {
  return new Date(date.getFullYear(), date.getMonth(), date.getDate());
}

function addDays(date: Date, days: number): Date {
  const next = new Date(date);
  next.setDate(next.getDate() + days);
  return next;
}

/** Fenêtre « semaine qui arrive » : du lundi prochain au dimanche suivant (7 j). */
export function nextWeekWindow(clock = new Date()): { start: Date; end: Date } {
  const today = startOfDay(clock);
  const day = today.getDay(); // 0=dim … 6=sam
  const daysUntilNextMonday = day === 0 ? 1 : day === 1 ? 7 : 8 - day;
  const start = addDays(today, daysUntilNextMonday);
  const end = addDays(start, 7);
  return { start, end };
}

/** Sépare les events à venir : équipes entraînées vs équipes joueur. */
export function splitPersonalUpcomingEvents(params: {
  events: UpcomingEvent[];
  coachedTeamIds: Set<string>;
  playedTeamIds: Set<string>;
  /** Id de fiche du viewer (= son uid). */
  memberId: string | null;
}): {
  coachedUpcomingEvents: UpcomingEvent[];
  playerUpcomingEvents: UpcomingEvent[];
} {
  const coachedUpcomingEvents = params.events
    .filter((event) => eventTouchesTeams(event, params.coachedTeamIds))
    .slice(0, HOME_PREVIEW_EVENT_LIMIT);

  const playerUpcomingEvents = params.events
    .filter((event) => {
      if (eventTouchesTeams(event, params.coachedTeamIds)) return false;
      return eventVisibleToPlayer({
        event,
        viewerTeamIds: params.playedTeamIds,
        memberId: params.memberId,
      });
    })
    .slice(0, HOME_PREVIEW_EVENT_LIMIT);

  return { coachedUpcomingEvents, playerUpcomingEvents };
}
