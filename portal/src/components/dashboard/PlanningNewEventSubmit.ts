import { eventTypeLabel, type EventType, type TeamOption } from "@/lib/firebase/eventService";
import type { PracticeLocation } from "@/lib/clubSetup/clubSetupDraft";
import type { PlanningGuestSelection } from "@/lib/planning/resolveGuestAudience";
import {
  PRACTICE_LOCATION_OTHER_VALUE,
  practiceLocationLabel,
} from "@/lib/planning/practiceLocationLabel";
import { convocationsCopy } from "@/lib/copy/convocationsCopy";
import type { ConvocationChecklistItem } from "./ConvocationChecklist";
import { parseDateInputValue } from "./PlanningNewEventDialogHelpers";

/** Données nécessaires à la validation / résolution d’un événement à créer. */
export type NewEventSubmitInput = {
  day: Date;
  type: EventType;
  title: string;
  startTime: string;
  endTime: string;
  meetingTime: string;
  matchVenue: "home" | "away";
  isRecurring: boolean;
  recurrenceEndDate: string;
  importantReminder: boolean;
  needsSingleTeam: boolean;
  isMatch: boolean;
  isTraining: boolean;
  isTournament: boolean;
  isOther: boolean;
  isMeeting: boolean;
  hasFreeTitle: boolean;
  selectedTeam: TeamOption | null;
  teams: TeamOption[];
  guests: PlanningGuestSelection[];
  guestAudience: { teamIds: string[]; teamMemberIds: string[]; allTeams: boolean };
  matchRosterItems: ConvocationChecklistItem[];
  matchCheckedKeys: Set<string>;
  useAwayLocationField: boolean;
  hasPracticeLocations: boolean;
  locationSelectValue: string;
  customLocation: string;
  practiceLocations: PracticeLocation[];
};

/** Champs à passer à `createClubEvent` (hors clubId / creatorId). */
export type NewEventCreatePayload = {
  type: EventType;
  title: string;
  startDate: Date;
  teamIds: string[];
  teamMemberIds: string[];
  excludedMemberIds: string[];
  allTeams: boolean;
  location: string;
  startTime: string;
  endTime: string | undefined;
  meetingTime: string | undefined;
  matchVenue: "home" | "away" | undefined;
  recurrenceEndDate: Date | null;
  importantReminder: boolean;
};

export type NewEventSubmitResult =
  | { error: string; payload: null }
  | { error: null; payload: NewEventCreatePayload };

/** Résout la valeur `location` à persister selon dropdown / Autre / extérieur. */
function resolveEventLocation(input: NewEventSubmitInput): string | null {
  if (input.useAwayLocationField || !input.hasPracticeLocations) {
    const trimmed = input.customLocation.trim();
    return trimmed || null;
  }
  if (input.locationSelectValue === PRACTICE_LOCATION_OTHER_VALUE) {
    const trimmed = input.customLocation.trim();
    return trimmed || null;
  }
  const index = Number(input.locationSelectValue);
  const location = input.practiceLocations[index];
  if (!location) return null;
  return practiceLocationLabel(location);
}

/**
 * Valide la saisie et résout le payload de création (titre, équipes,
 * convocations, récurrence, lieu). Retourne la première erreur de
 * validation, ou le payload prêt pour `createClubEvent`.
 */
export function resolveNewEventSubmit(
  input: NewEventSubmitInput,
): NewEventSubmitResult {
  const {
    needsSingleTeam,
    selectedTeam,
    isMatch,
    isTraining,
    isTournament,
    isOther,
    isMeeting,
    hasFreeTitle,
  } = input;

  if (needsSingleTeam && !selectedTeam) {
    return { error: "Choisissez une équipe.", payload: null };
  }
  if (
    isMatch &&
    input.matchRosterItems.length > 0 &&
    input.matchCheckedKeys.size === 0
  ) {
    return { error: convocationsCopy.createNoneChecked, payload: null };
  }
  if (isTournament && input.guests.length === 0) {
    return {
      error: "Ajoutez au moins une équipe ou une catégorie.",
      payload: null,
    };
  }
  if (isOther && !input.title.trim()) {
    return { error: "Titre requis.", payload: null };
  }
  const resolvedLocation = resolveEventLocation(input);
  if (!resolvedLocation) {
    return {
      error: input.useAwayLocationField
        ? "Lieu du match requis."
        : "Lieu requis.",
      payload: null,
    };
  }
  if (!isMatch) {
    const [startHour, startMinute] = input.startTime.split(":").map(Number);
    const [endHour, endMinute] = input.endTime.split(":").map(Number);
    const startMinutes = startHour * 60 + startMinute;
    const endMinutes = endHour * 60 + endMinute;
    if (endMinutes <= startMinutes) {
      return {
        error: "L'heure de fin doit être après le début.",
        payload: null,
      };
    }
  }

  let resolvedRecurrenceEnd: Date | null = null;
  if (isTraining && input.isRecurring) {
    resolvedRecurrenceEnd = parseDateInputValue(input.recurrenceEndDate);
    if (!resolvedRecurrenceEnd) {
      return {
        error: "Date de fin de récurrence invalide.",
        payload: null,
      };
    }
    const eventDay = new Date(
      input.day.getFullYear(),
      input.day.getMonth(),
      input.day.getDate(),
    );
    if (resolvedRecurrenceEnd.getTime() < eventDay.getTime()) {
      return {
        error: "La date de fin doit être après le début de la série.",
        payload: null,
      };
    }
  }

  let resolvedTeamIds: string[] = [];
  let resolvedMemberIds: string[] = [];
  let resolvedExcludedIds: string[] = [];
  // Aligné Flutter : titre = nom d'équipe (le type est affiché à part).
  let resolvedTitle = "";

  if (needsSingleTeam && selectedTeam) {
    resolvedTeamIds = [selectedTeam.id];
    resolvedMemberIds = selectedTeam.playerIds;
    if (isMatch) {
      // Décochés : hors `teamMemberIds`, listés dans `excludedMemberIds`.
      resolvedExcludedIds = input.matchRosterItems
        .map((item) => item.key)
        .filter((key) => !input.matchCheckedKeys.has(key));
    }
    resolvedTitle = selectedTeam.name;
  } else if (isTournament || hasFreeTitle) {
    // « Autre » / « Réunion » : invités optionnels (audience RSVP vide si aucun).
    resolvedTeamIds = input.guestAudience.teamIds;
    resolvedMemberIds = input.guestAudience.teamMemberIds;
    if (isOther) {
      resolvedTitle = input.title.trim();
    } else if (isMeeting) {
      // Titre facultatif : « Réunion » seul si rien n'est saisi.
      resolvedTitle = input.title.trim() || eventTypeLabel(input.type);
    } else {
      const guestLabels = input.guests
        .slice(0, 3)
        .map((guest) => {
          if (guest.kind === "team") {
            return (
              input.teams.find((team) => team.id === guest.id)?.name ?? guest.id
            );
          }
          return guest.id;
        });
      const suffix =
        input.guests.length > 3
          ? `${guestLabels.join(", ")}…`
          : guestLabels.join(", ");
      resolvedTitle = suffix || eventTypeLabel(input.type);
    }
  } else {
    resolvedTitle = eventTypeLabel(input.type);
  }

  return {
    error: null,
    payload: {
      type: input.type,
      title: resolvedTitle,
      startDate: input.day,
      teamIds: resolvedTeamIds,
      teamMemberIds: resolvedMemberIds,
      excludedMemberIds: resolvedExcludedIds,
      allTeams: !needsSingleTeam && input.guestAudience.allTeams,
      location: resolvedLocation,
      startTime: input.startTime,
      endTime: isMatch ? undefined : input.endTime,
      meetingTime: isMatch ? input.meetingTime : undefined,
      matchVenue: isMatch ? input.matchVenue : undefined,
      recurrenceEndDate: resolvedRecurrenceEnd,
      importantReminder: input.importantReminder,
    },
  };
}
