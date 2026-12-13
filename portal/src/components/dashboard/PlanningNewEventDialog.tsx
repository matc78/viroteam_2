"use client";

import { FormEvent, useMemo, useState } from "react";
import {
  createClubEvent,
  importantReminderByDefault,
  type EventType,
  type PlanningPersonOption,
  type TeamOption,
} from "@/lib/firebase/eventService";
import type { PracticeLocation } from "@/lib/clubSetup/clubSetupDraft";
import {
  recurrenceEndForEventDay,
  resolveSeasonEndDate,
} from "@/lib/planning/seasonEnd";
import type { CreateEventDraft } from "./PlanningCalendar";
import {
  defaultPracticeLocationSelectValue,
  PRACTICE_LOCATION_OTHER_VALUE,
  practiceLocationLabel,
} from "@/lib/planning/practiceLocationLabel";
import {
  resolveGuestAudience,
  type PlanningGuestSelection,
} from "@/lib/planning/resolveGuestAudience";
import { buildGuestDirectoryFromPeople } from "@/lib/planning/eventGuestRows";
import { defaultExcludedPlayerIds } from "@/lib/planning/eventConvocations";
import { FadeScrollArea } from "@/components/dashboard/FadeScrollArea";
import { useDialogA11y } from "@/lib/ui/useDialogA11y";
import panelStyles from "./DashboardPanel.module.css";
import styles from "./PlanningNewEventDialog.module.css";
import {
  snapToQuarterHour,
  shiftTimeLabel,
  toDateInputValue,
  END_TIME_OPTIONS,
  START_TIME_OPTIONS,
} from "./PlanningNewEventDialogHelpers";
import { useNewEventMatchRoster } from "./useNewEventMatchRoster";
import { useNewEventDialogPosition } from "./useNewEventDialogPosition";
import { resolveNewEventSubmit } from "./PlanningNewEventSubmit";
import { NewEventDialogHeader } from "./NewEventDialogHeader";
import { NewEventTypeGrid } from "./NewEventTypeGrid";
import { NewEventTeamField, NewEventGuestFields } from "./NewEventGuestFields";
import { NewEventTimeFields } from "./NewEventTimeFields";
import { NewEventLocationFields } from "./NewEventLocationFields";
import {
  NewEventRecurrenceFields,
  NewEventImportantReminderFields,
} from "./NewEventRecurrenceFields";
import {
  NewEventVenueField,
  NewEventConvocationsField,
} from "./NewEventMatchFields";

/** Props du dialog de création d'événement. */
type PlanningNewEventDialogProps = {
  day: Date;
  /** Heure de début préremplie (`HH:mm`, pas de 15 min). */
  initialStartTime?: string;
  /** Heure de fin préremplie (`HH:mm`, pas de 15 min). */
  initialEndTime?: string;
  /** Ancrage viewport pour placer le dialog à côté de la sélection. */
  anchor?: CreateEventDraft["anchor"] | null;
  clubId: string;
  creatorId: string;
  teams: TeamOption[];
  categories: string[];
  people: PlanningPersonOption[];
  /** Lieux de pratique du club (dropdown Lieu). */
  practiceLocations?: PracticeLocation[];
  /** Fin de saison du club (sinon défaut 30 juin). */
  seasonEndDate?: Date | null;
  onClose: () => void;
  onCreated: () => void;
};

/** Dialog pour créer un événement (jour + plage horaire optionnelle). */
export function PlanningNewEventDialog({
  day,
  initialStartTime = "18:00",
  initialEndTime = "19:30",
  anchor = null,
  clubId,
  creatorId,
  teams,
  categories,
  people,
  practiceLocations = [],
  seasonEndDate = null,
  onClose,
  onCreated,
}: PlanningNewEventDialogProps) {
  const resolvedSeasonEnd = useMemo(
    () =>
      recurrenceEndForEventDay(day, resolveSeasonEndDate(seasonEndDate, day)),
    [day, seasonEndDate],
  );
  const panelRef = useDialogA11y({ onClose });
  const [type, setType] = useState<EventType>("training");
  const [teamId, setTeamId] = useState(teams[0]?.id ?? "");
  const [guests, setGuests] = useState<PlanningGuestSelection[]>([]);
  const [title, setTitle] = useState("");
  const [startTime, setStartTime] = useState(() =>
    snapToQuarterHour(initialStartTime, START_TIME_OPTIONS),
  );
  const [endTime, setEndTime] = useState(() =>
    snapToQuarterHour(initialEndTime, END_TIME_OPTIONS),
  );
  const [meetingTime, setMeetingTime] = useState(() =>
    snapToQuarterHour(
      shiftTimeLabel(initialStartTime, -30),
      START_TIME_OPTIONS,
    ),
  );
  const [matchVenue, setMatchVenue] = useState<"home" | "away">("home");
  const [locationSelectValue, setLocationSelectValue] = useState(() =>
    defaultPracticeLocationSelectValue(practiceLocations),
  );
  const [customLocation, setCustomLocation] = useState("");
  const [isRecurring, setIsRecurring] = useState(false);
  const [importantReminder, setImportantReminder] = useState(false);
  /** Vrai dès que l'admin coche / décoche lui-même le rappel J-7. */
  const [importantReminderEdited, setImportantReminderEdited] =
    useState(false);
  const [recurrenceEndDate, setRecurrenceEndDate] = useState(() =>
    toDateInputValue(
      recurrenceEndForEventDay(day, resolveSeasonEndDate(seasonEndDate, day)),
    ),
  );
  const [error, setError] = useState<string | null>(null);
  const [saving, setSaving] = useState(false);

  const teamSelectOptions = useMemo(
    () =>
      teams.map((team) => ({
        value: team.id,
        label: team.category
          ? `${team.name} (${team.category})`
          : team.name,
      })),
    [teams],
  );

  const locationSelectOptions = useMemo(
    () => [
      ...practiceLocations.map((location, index) => ({
        value: String(index),
        label: practiceLocationLabel(location),
      })),
      { value: PRACTICE_LOCATION_OTHER_VALUE, label: "Autre" },
    ],
    [practiceLocations],
  );

  const selectedTeam = useMemo(
    () => teams.find((team) => team.id === teamId) ?? null,
    [teams, teamId],
  );

  const isMatch = type === "match";
  const isTraining = type === "training";
  const isTournament = type === "tournament";
  const isOther = type === "other";
  const isMeeting = type === "meeting";
  /** « Autre » / « Réunion » : titre libre + invités optionnels. */
  const hasFreeTitle = isOther || isMeeting;
  const needsSingleTeam = isTraining || isMatch;
  const useAwayLocationField = isMatch && matchVenue === "away";
  const hasPracticeLocations = practiceLocations.length > 0;
  const useLocationDropdown = !useAwayLocationField && hasPracticeLocations;
  const useCustomLocationField =
    useAwayLocationField ||
    !hasPracticeLocations ||
    locationSelectValue === PRACTICE_LOCATION_OTHER_VALUE;
  const guestAudience = useMemo(
    () => resolveGuestAudience(guests, teams, people),
    [guests, teams, people],
  );
  const peopleDirectory = useMemo(
    () => buildGuestDirectoryFromPeople(people),
    [people],
  );
  const {
    matchRosterItems,
    matchCheckedKeys,
    handleMatchCheckedChange,
    setExcludedPlayerIds,
  } = useNewEventMatchRoster({
    isMatch,
    selectedTeam,
    peopleDirectory,
    initialType: "training",
    initialTeam: teams[0] ?? null,
  });

  const position = useNewEventDialogPosition({
    anchor,
    panelRef,
    layoutDeps: [
      type,
      matchVenue,
      error,
      isMatch,
      isTraining,
      isTournament,
      isOther,
      hasFreeTitle,
      isRecurring,
      needsSingleTeam,
      guests.length,
      matchRosterItems.length,
      useLocationDropdown,
      useCustomLocationField,
    ],
  });

  function resetLocationToDefault() {
    setLocationSelectValue(
      defaultPracticeLocationSelectValue(practiceLocations),
    );
    setCustomLocation("");
  }

  function handleTeamChange(nextTeamId: string) {
    setTeamId(nextTeamId);
    setExcludedPlayerIds(
      defaultExcludedPlayerIds(
        type,
        teams.find((team) => team.id === nextTeamId) ?? null,
      ),
    );
  }

  function handleTypeChange(nextType: EventType) {
    setType(nextType);
    setError(null);
    // Équipe effective après le changement : la première si aucune n'est
    // choisie (passage d'un type sans équipe à Match).
    setExcludedPlayerIds(
      defaultExcludedPlayerIds(nextType, selectedTeam ?? teams[0] ?? null),
    );
    if (!importantReminderEdited) {
      setImportantReminder(importantReminderByDefault(nextType));
    }
    if (nextType !== "training") {
      setIsRecurring(false);
    }
    if (
      nextType === "other" ||
      nextType === "meeting" ||
      nextType === "tournament"
    ) {
      setTeamId("");
      setGuests([]);
      resetLocationToDefault();
      return;
    }
    if (nextType === "training" || nextType === "match") {
      setGuests([]);
      if (!teamId && teams[0]) setTeamId(teams[0].id);
    }
    if (nextType === "match") {
      setMatchVenue("home");
    }
    resetLocationToDefault();
  }

  function handleRecurringChange(checked: boolean) {
    setIsRecurring(checked);
    setError(null);
    if (checked) {
      setRecurrenceEndDate(toDateInputValue(resolvedSeasonEnd));
    }
  }

  function handleMatchVenueChange(venue: "home" | "away") {
    setMatchVenue(venue);
    setError(null);
    if (venue === "home") {
      resetLocationToDefault();
      return;
    }
    setCustomLocation("");
  }

  async function handleSubmit(formEvent: FormEvent<HTMLFormElement>) {
    formEvent.preventDefault();
    if (saving) return;

    const { error: validationError, payload } = resolveNewEventSubmit({
      day,
      type,
      title,
      startTime,
      endTime,
      meetingTime,
      matchVenue,
      isRecurring,
      recurrenceEndDate,
      importantReminder,
      needsSingleTeam,
      isMatch,
      isTraining,
      isTournament,
      isOther,
      isMeeting,
      hasFreeTitle,
      selectedTeam,
      teams,
      guests,
      guestAudience,
      matchRosterItems,
      matchCheckedKeys,
      useAwayLocationField,
      hasPracticeLocations,
      locationSelectValue,
      customLocation,
      practiceLocations,
    });
    if (validationError || !payload) {
      setError(validationError);
      return;
    }

    setError(null);
    setSaving(true);
    try {
      await createClubEvent({
        clubId,
        creatorId,
        ...payload,
      });
      onCreated();
      onClose();
    } catch (err: unknown) {
      setError(
        err instanceof Error
          ? err.message
          : "Impossible de créer l'événement.",
      );
    } finally {
      setSaving(false);
    }
  }

  const anchored = Boolean(anchor && position);

  return (
    <div
      className={styles.backdrop}
      data-anchored={anchored ? "true" : "false"}
      role="presentation"
      onClick={onClose}
    >
      <FadeScrollArea
        wrapRef={panelRef}
        className={`${panelStyles.panel} ${styles.panel}`}
        viewportClassName={styles.panelContent}
        data-tone="cyan"
        data-side={position?.side ?? "center"}
        role="dialog"
        aria-modal="true"
        aria-labelledby="new-event-title"
        style={
          anchored && position
            ? { left: position.left, top: position.top }
            : undefined
        }
        onClick={(mouseEvent) => mouseEvent.stopPropagation()}
      >
        <NewEventDialogHeader day={day} onClose={onClose} />

        <form className={styles.form} onSubmit={handleSubmit}>
          <NewEventTypeGrid
            type={type}
            saving={saving}
            onTypeChange={handleTypeChange}
          />

          {needsSingleTeam ? (
            <NewEventTeamField
              teamId={teamId}
              teamSelectOptions={teamSelectOptions}
              saving={saving}
              onTeamChange={handleTeamChange}
            />
          ) : null}

          <NewEventGuestFields
            type={type}
            teams={teams}
            categories={categories}
            people={people}
            title={title}
            guests={guests}
            saving={saving}
            onTitleChange={setTitle}
            onGuestsChange={setGuests}
          />

          {isMatch ? (
            <NewEventVenueField
              matchVenue={matchVenue}
              saving={saving}
              onVenueChange={handleMatchVenueChange}
            />
          ) : null}

          {isMatch && selectedTeam ? (
            <NewEventConvocationsField
              matchRosterItems={matchRosterItems}
              matchCheckedKeys={matchCheckedKeys}
              saving={saving}
              error={error}
              onChange={(nextCheckedKeys) => {
                setError(null);
                handleMatchCheckedChange(nextCheckedKeys);
              }}
            />
          ) : null}

          <NewEventTimeFields
            isMatch={isMatch}
            startTime={startTime}
            endTime={endTime}
            meetingTime={meetingTime}
            saving={saving}
            onStartTimeChange={setStartTime}
            onEndTimeChange={setEndTime}
            onMeetingTimeChange={setMeetingTime}
          />

          <NewEventLocationFields
            useLocationDropdown={useLocationDropdown}
            useCustomLocationField={useCustomLocationField}
            useAwayLocationField={useAwayLocationField}
            locationSelectValue={locationSelectValue}
            locationSelectOptions={locationSelectOptions}
            customLocation={customLocation}
            saving={saving}
            onLocationSelectChange={setLocationSelectValue}
            onCustomLocationChange={setCustomLocation}
          />

          {isTraining ? (
            <NewEventRecurrenceFields
              day={day}
              isRecurring={isRecurring}
              recurrenceEndDate={recurrenceEndDate}
              saving={saving}
              onRecurringChange={handleRecurringChange}
              onRecurrenceEndChange={setRecurrenceEndDate}
            />
          ) : null}

          <NewEventImportantReminderFields
            importantReminder={importantReminder}
            saving={saving}
            onImportantReminderChange={(checked) => {
              setImportantReminderEdited(true);
              setImportantReminder(checked);
            }}
          />

          {error ? (
            <p id="new-event-error" className={styles.error} role="alert">
              {error}
            </p>
          ) : null}

          <div className={styles.actions}>
            <button
              type="button"
              className={styles.cancelButton}
              onClick={onClose}
              disabled={saving}
            >
              Annuler
            </button>
            <button
              type="submit"
              className={styles.submitButton}
              disabled={saving}
            >
              {saving
                ? "Création…"
                : isTraining && isRecurring
                  ? "Créer la série"
                  : "Créer"}
            </button>
          </div>
        </form>
      </FadeScrollArea>
    </div>
  );
}
