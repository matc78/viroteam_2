"use client";

import type { PlanningGuestSelection } from "@/lib/planning/resolveGuestAudience";
import type { EventType, PlanningPersonOption, TeamOption } from "@/lib/firebase/eventService";
import { PlanningGuestPicker } from "./PlanningGuestPicker";
import { PlanningSelect } from "./PlanningSelect";
import styles from "./PlanningNewEventDialog.module.css";

/** Champ « Équipe » (entraînement / match). */
export function NewEventTeamField({
  teamId,
  teamSelectOptions,
  saving,
  onTeamChange,
}: {
  teamId: string;
  teamSelectOptions: Array<{ value: string; label: string }>;
  saving: boolean;
  onTeamChange: (nextTeamId: string) => void;
}) {
  return (
    <div className={styles.field}>
      <label className={styles.label} htmlFor="new-event-team">
        Équipe
      </label>
      <PlanningSelect
        id="new-event-team"
        value={teamId}
        options={teamSelectOptions}
        onChange={onTeamChange}
        required
        disabled={saving}
        placeholder="Choisir une équipe…"
      />
    </div>
  );
}

/** Champs « Équipes et catégories » (tournoi) et « Titre + Invités » (autre / réunion). */
export function NewEventGuestFields({
  type,
  teams,
  categories,
  people,
  title,
  guests,
  saving,
  onTitleChange,
  onGuestsChange,
}: {
  type: EventType;
  teams: TeamOption[];
  categories: string[];
  people: PlanningPersonOption[];
  title: string;
  guests: PlanningGuestSelection[];
  saving: boolean;
  onTitleChange: (title: string) => void;
  onGuestsChange: (guests: PlanningGuestSelection[]) => void;
}) {
  const isTournament = type === "tournament";
  const isOther = type === "other";
  const isMeeting = type === "meeting";
  /** « Autre » / « Réunion » : titre libre + invités optionnels. */
  const hasFreeTitle = isOther || isMeeting;
  if (!isTournament && !hasFreeTitle) return null;

  return (
    <>
      {isTournament ? (
        <div className={styles.field}>
          <label className={styles.label} htmlFor="new-event-guests">
            Équipes et catégories
          </label>
          <PlanningGuestPicker
            id="new-event-guests"
            teams={teams}
            categories={categories}
            allowedKinds={["team", "category"]}
            value={guests}
            onChange={onGuestsChange}
            disabled={saving}
            placeholder="Ajouter une équipe ou catégorie…"
          />
        </div>
      ) : null}

      {hasFreeTitle ? (
        <>
          <div className={styles.field}>
            <label className={styles.label} htmlFor="new-event-title-input">
              {isMeeting ? "Titre (facultatif)" : "Titre"}
            </label>
            <input
              id="new-event-title-input"
              className={styles.input}
              value={title}
              onChange={(changeEvent) => onTitleChange(changeEvent.target.value)}
              placeholder={
                isMeeting ? "AG, réunion des parents…" : "Stage, soirée du club…"
              }
              required={isOther}
              disabled={saving}
            />
          </div>
          <div className={styles.field}>
            <label className={styles.label} htmlFor="new-event-guests">
              Invités
            </label>
            <PlanningGuestPicker
              id="new-event-guests"
              teams={teams}
              categories={categories}
              people={people}
              allowedKinds={["club", "team", "category", "person"]}
              value={guests}
              onChange={onGuestsChange}
              disabled={saving}
              placeholder="Tout le club, équipes, catégories, personnes…"
            />
            {guests.length === 0 ? (
              <p className={styles.hint}>
                Seuls les invités verront l&apos;événement dans leur planning.
                Sans invités, il reste visible uniquement par le bureau et
                les coachs.
              </p>
            ) : null}
          </div>
        </>
      ) : null}
    </>
  );
}
