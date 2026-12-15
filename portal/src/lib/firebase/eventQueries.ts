import {
  collection,
  doc,
  getDoc,
  getDocs,
  limit,
  onSnapshot,
  orderBy,
  query,
  type Unsubscribe,
  where,
} from "firebase/firestore";
import { Timestamp } from "firebase/firestore";
import { getAppFirestore } from "./app";
import { Collections, Fields } from "./constants";
import { getClub } from "./clubService";
import {
  dateOnly,
  eventCalendarDate,
  formatDateId,
  isWithinUpcomingPlanningWindow,
  UPCOMING_PLANNING_HORIZON_DAYS,
  type ClubEventView,
  type PlanningPageData,
  type PlanningPersonOption,
  type TeamOption,
} from "./eventTypes";
import { parseClubEvent } from "./eventParsing";
import {
  loadPlanningPeopleForClub,
  loadTeamsByIds,
  loadTeamsForClub,
} from "./eventTeams";
import { resolveSeasonEndDate } from "@/lib/planning/seasonEnd";

export function eventsCollection(clubId: string) {
  return collection(
    getAppFirestore(),
    Collections.clubs,
    clubId,
    Collections.events,
  );
}

async function queryEventsByDateIdRange(
  clubId: string,
  startDateId: string,
  endDateId: string,
): Promise<Array<{ id: string; data: Record<string, unknown> }>> {
  const eventsCol = eventsCollection(clubId);

  try {
    const rangeQuery = query(
      eventsCol,
      where(Fields.dateId, ">=", startDateId),
      where(Fields.dateId, "<=", endDateId),
      orderBy(Fields.dateId, "asc"),
      limit(200),
    );
    const snap = await getDocs(rangeQuery);
    return snap.docs.map((docSnap) => ({
      id: docSnap.id,
      data: docSnap.data() as Record<string, unknown>,
    }));
  } catch {
    try {
      const fallbackQuery = query(
        eventsCol,
        where(Fields.dateId, ">=", startDateId),
        orderBy(Fields.dateId, "asc"),
        limit(200),
      );
      const snap = await getDocs(fallbackQuery);
      return snap.docs
        .map((docSnap) => ({
          id: docSnap.id,
          data: docSnap.data() as Record<string, unknown>,
        }))
        .filter(({ data }) => {
          const dateId = String(data[Fields.dateId] ?? "");
          return dateId <= endDateId;
        });
    } catch {
      const snap = await getDocs(query(eventsCol, limit(120)));
      return snap.docs.map((docSnap) => ({
        id: docSnap.id,
        data: docSnap.data() as Record<string, unknown>,
      }));
    }
  }
}

export async function queryUpcomingRawEvents(clubId: string): Promise<
  Array<{ id: string; data: Record<string, unknown> }>
> {
  const today = dateOnly(new Date());
  const horizonEnd = new Date(today);
  horizonEnd.setDate(horizonEnd.getDate() + UPCOMING_PLANNING_HORIZON_DAYS);
  return queryEventsByDateIdRange(
    clubId,
    formatDateId(today),
    formatDateId(horizonEnd),
  );
}

/** Événements à venir d’une équipe (`date` ≥ aujourd’hui). */
export async function queryUpcomingTeamEvents(
  clubId: string,
  teamId: string,
): Promise<Array<{ id: string; data: Record<string, unknown> }>> {
  const today = dateOnly(new Date());
  const eventsCol = eventsCollection(clubId);
  try {
    const snap = await getDocs(
      query(
        eventsCol,
        where(Fields.teamIds, "array-contains", teamId),
        where(Fields.date, ">=", Timestamp.fromDate(today)),
        limit(200),
      ),
    );
    return snap.docs.map((docSnap) => ({
      id: docSnap.id,
      data: docSnap.data() as Record<string, unknown>,
    }));
  } catch {
    const fallback = await queryUpcomingRawEvents(clubId);
    return fallback.filter(({ data }) => {
      const teamIds = Array.isArray(data[Fields.teamIds])
        ? (data[Fields.teamIds] as unknown[]).map(String)
        : [];
      return teamIds.includes(teamId);
    });
  }
}

/**
 * Charge un événement club par id (deep-link hors fenêtre calendrier).
 * Retourne null si absent ou annulé.
 */
export async function getClubEvent(
  clubId: string,
  eventId: string,
  teams: TeamOption[] = [],
): Promise<ClubEventView | null> {
  const eventDocument = doc(eventsCollection(clubId), eventId);
  const snap = await getDoc(eventDocument);
  if (!snap.exists()) return null;
  const teamNameById = new Map(teams.map((team) => [team.id, team.name]));
  return parseClubEvent(
    snap.id,
    snap.data() as Record<string, unknown>,
    teamNameById,
  );
}

/**
 * Écoute un événement club en temps réel (RSVP, convocation). `onNext`
 * reçoit `null` si le document est absent, supprimé ou annulé.
 */
export function watchClubEvent(
  params: { clubId: string; eventId: string },
  onNext: (event: ClubEventView | null) => void,
  onError: (error: Error) => void,
): Unsubscribe {
  return onSnapshot(
    doc(eventsCollection(params.clubId), params.eventId),
    (snap) =>
      onNext(
        snap.exists()
          ? parseClubEvent(snap.id, snap.data() as Record<string, unknown>)
          : null,
      ),
    (error) => onError(error),
  );
}

/**
 * Événements à venir d’une équipe pour un parent : uniquement
 * `where teamIds array-contains <teamId>` (seule forme autorisée par les
 * règles). Tente d’abord la requête indexée (`date >=`), sinon filtre la date
 * côté client — jamais de lecture globale des events.
 */
async function queryUpcomingTeamEventsForGuardian(
  clubId: string,
  teamId: string,
): Promise<Array<{ id: string; data: Record<string, unknown> }>> {
  const today = dateOnly(new Date());
  const eventsCol = eventsCollection(clubId);
  try {
    const snap = await getDocs(
      query(
        eventsCol,
        where(Fields.teamIds, "array-contains", teamId),
        where(Fields.date, ">=", Timestamp.fromDate(today)),
        limit(200),
      ),
    );
    return snap.docs.map((docSnap) => ({
      id: docSnap.id,
      data: docSnap.data() as Record<string, unknown>,
    }));
  } catch {
    const snap = await getDocs(
      query(
        eventsCol,
        where(Fields.teamIds, "array-contains", teamId),
        limit(300),
      ),
    );
    return snap.docs
      .map((docSnap) => ({
        id: docSnap.id,
        data: docSnap.data() as Record<string, unknown>,
      }))
      .filter(({ data }) => {
        const eventDate = eventCalendarDate(data);
        return (
          eventDate !== null &&
          dateOnly(eventDate).getTime() >= today.getTime()
        );
      });
  }
}

/**
 * Événements à venir (fenêtre 14 jours) visibles par un parent : une requête
 * par équipe de l’enfant, dédoublonnées, sans synchronisation d’audience
 * (un parent ne peut pas écrire les events).
 */
export async function loadUpcomingEventsForGuardian(
  clubId: string,
  childTeamIds: string[],
  options: { limit?: number; teams?: TeamOption[] } = {},
): Promise<ClubEventView[]> {
  const teamIds = [...new Set(childTeamIds.map(String).filter(Boolean))];
  if (teamIds.length === 0) return [];

  const teams = options.teams ?? (await loadTeamsByIds(clubId, teamIds));
  const teamNameById = new Map(teams.map((team) => [team.id, team.name]));

  const perTeam = await Promise.all(
    teamIds.map((teamId) => queryUpcomingTeamEventsForGuardian(clubId, teamId)),
  );
  const byId = new Map<string, Record<string, unknown>>();
  for (const rows of perTeam) {
    for (const { id, data } of rows) {
      if (!byId.has(id)) byId.set(id, data);
    }
  }

  const parsed = [...byId.entries()]
    .map(([id, data]) => parseClubEvent(id, data, teamNameById))
    .filter((event): event is ClubEventView => event !== null)
    .filter((event) => isWithinUpcomingPlanningWindow(new Date(event.startsAt)))
    .sort(
      (a, b) => new Date(a.startsAt).getTime() - new Date(b.startsAt).getTime(),
    );

  const maxItems = options.limit ?? parsed.length;
  return parsed.slice(0, maxItems);
}

/**
 * Events d’une équipe dans une plage de dates (parent / guardian).
 * Même contrainte règles : `teamIds array-contains` uniquement.
 */
async function queryTeamEventsInRangeForGuardian(
  clubId: string,
  teamId: string,
  rangeStart: Date,
  rangeEnd: Date,
): Promise<Array<{ id: string; data: Record<string, unknown> }>> {
  const start = dateOnly(rangeStart);
  const end = dateOnly(rangeEnd);
  const eventsCol = eventsCollection(clubId);
  try {
    const snap = await getDocs(
      query(
        eventsCol,
        where(Fields.teamIds, "array-contains", teamId),
        where(Fields.date, ">=", Timestamp.fromDate(start)),
        where(Fields.date, "<=", Timestamp.fromDate(end)),
        limit(400),
      ),
    );
    return snap.docs.map((docSnap) => ({
      id: docSnap.id,
      data: docSnap.data() as Record<string, unknown>,
    }));
  } catch {
    const snap = await getDocs(
      query(
        eventsCol,
        where(Fields.teamIds, "array-contains", teamId),
        limit(400),
      ),
    );
    const startMs = start.getTime();
    const endMs = end.getTime();
    return snap.docs
      .map((docSnap) => ({
        id: docSnap.id,
        data: docSnap.data() as Record<string, unknown>,
      }))
      .filter(({ data }) => {
        const eventDate = eventCalendarDate(data);
        if (!eventDate) return false;
        const dayMs = dateOnly(eventDate).getTime();
        return dayMs >= startMs && dayMs <= endMs;
      });
  }
}

/**
 * Planning calendrier parent : events des équipes enfants sur une plage,
 * une requête par équipe (pas de list globale).
 */
export async function loadPlanningEventsForGuardian(
  clubId: string,
  childTeamIds: string[],
  options: { start: Date; end: Date; teams?: TeamOption[] },
): Promise<{ events: ClubEventView[]; teams: TeamOption[] }> {
  const teamIds = [...new Set(childTeamIds.map(String).filter(Boolean))];
  if (teamIds.length === 0) {
    return { events: [], teams: [] };
  }

  const teams = options.teams ?? (await loadTeamsByIds(clubId, teamIds));
  const teamNameById = new Map(teams.map((team) => [team.id, team.name]));
  const start = dateOnly(options.start);
  const end = dateOnly(options.end);

  const perTeam = await Promise.all(
    teamIds.map((teamId) =>
      queryTeamEventsInRangeForGuardian(clubId, teamId, start, end),
    ),
  );
  const byId = new Map<string, Record<string, unknown>>();
  for (const rows of perTeam) {
    for (const { id, data } of rows) {
      if (!byId.has(id)) byId.set(id, data);
    }
  }

  const startMs = start.getTime();
  const endMs = end.getTime();
  const events = [...byId.entries()]
    .map(([id, data]) => parseClubEvent(id, data, teamNameById))
    .filter((event): event is ClubEventView => event !== null)
    .filter((event) => {
      const dayMs = dateOnly(new Date(event.startsAt)).getTime();
      return dayMs >= startMs && dayMs <= endMs;
    })
    .sort(
      (a, b) => new Date(a.startsAt).getTime() - new Date(b.startsAt).getTime(),
    );

  return { events, teams };
}

/** Charge les données complètes de la page planning (plage calendrier élargie). */
export async function loadPlanningPageData(
  clubId: string,
  options: { start?: Date; end?: Date } = {},
): Promise<PlanningPageData> {
  const [teams, people, club] = await Promise.all([
    loadTeamsForClub(clubId),
    loadPlanningPeopleForClub(clubId),
    getClub(clubId),
  ]);
  const teamNameById = new Map(teams.map((team) => [team.id, team.name]));
  const seasonEndDate = resolveSeasonEndDate(club?.seasonEndDate ?? null);

  const start =
    options.start ??
    (() => {
      const today = dateOnly(new Date());
      return new Date(today.getFullYear(), today.getMonth() - 1, 1);
    })();
  const end =
    options.end ??
    (() => {
      const today = dateOnly(new Date());
      return new Date(today.getFullYear(), today.getMonth() + 2, 0);
    })();

  const rawEvents = await queryEventsByDateIdRange(
    clubId,
    formatDateId(dateOnly(start)),
    formatDateId(dateOnly(end)),
  );

  const startMs = dateOnly(start).getTime();
  const endMs = dateOnly(end).getTime();

  const events = rawEvents
    .map(({ id, data }) => parseClubEvent(id, data, teamNameById))
    .filter((event): event is ClubEventView => event !== null)
    .filter((event) => {
      const dayMs = dateOnly(new Date(event.startsAt)).getTime();
      return dayMs >= startMs && dayMs <= endMs;
    })
    .sort(
      (a, b) => new Date(a.startsAt).getTime() - new Date(b.startsAt).getTime(),
    );

  const { coaches, players } = splitPlanningPeopleByRoster(people, teams);
  const admins = people.filter((person) => person.badge === "admin");
  const categories = Array.from(
    new Set(
      teams
        .map((team) => team.category)
        .filter((category) => category.length > 0),
    ),
  ).sort((a, b) => a.localeCompare(b, "fr"));

  return {
    events,
    teams,
    coaches,
    players,
    admins,
    categories,
    seasonEndDate,
  };
}

/**
 * Sépare coachs / joueurs à partir des rosters d’équipes (prioritaire),
 * puis complète avec le badge de la fiche pour les membres hors roster.
 */
function splitPlanningPeopleByRoster(
  people: PlanningPersonOption[],
  teams: TeamOption[],
): {
  coaches: PlanningPersonOption[];
  players: PlanningPersonOption[];
} {
  const peopleById = new Map(people.map((person) => [person.id, person]));

  const coachesById = new Map<string, PlanningPersonOption>();
  const playersById = new Map<string, PlanningPersonOption>();

  for (const team of teams) {
    for (const coachId of team.coachIds) {
      const person = peopleById.get(coachId);
      if (person) coachesById.set(person.id, person);
    }
    for (const playerId of team.playerIds) {
      const person = peopleById.get(playerId);
      if (person) playersById.set(person.id, person);
    }
  }

  // Membres hors roster : classés via le badge de la fiche.
  for (const person of people) {
    if (coachesById.has(person.id) || playersById.has(person.id)) continue;
    if (person.badge === "coach") coachesById.set(person.id, person);
    if (person.badge === "player") playersById.set(person.id, person);
  }

  const byName = (a: PlanningPersonOption, b: PlanningPersonOption) =>
    a.name.localeCompare(b.name, "fr");

  return {
    coaches: [...coachesById.values()].sort(byName),
    players: [...playersById.values()].sort(byName),
  };
}
