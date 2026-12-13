"use client";

import { PlanningTimeSelect } from "./PlanningTimeSelect";
import styles from "./PlanningNewEventDialog.module.css";
import { END_TIME_OPTIONS, START_TIME_OPTIONS } from "./PlanningNewEventDialogHelpers";

/** Champs horaires : heure + RDV pour un match, début / fin sinon. */
export function NewEventTimeFields({
  isMatch,
  startTime,
  endTime,
  meetingTime,
  saving,
  onStartTimeChange,
  onEndTimeChange,
  onMeetingTimeChange,
}: {
  isMatch: boolean;
  startTime: string;
  endTime: string;
  meetingTime: string;
  saving: boolean;
  onStartTimeChange: (value: string) => void;
  onEndTimeChange: (value: string) => void;
  onMeetingTimeChange: (value: string) => void;
}) {
  if (isMatch) {
    return (
      <div className={styles.grid2}>
        <div className={styles.field}>
          <label className={styles.label} htmlFor="new-event-start">
            Heure du match
          </label>
          <PlanningTimeSelect
            id="new-event-start"
            value={startTime}
            options={START_TIME_OPTIONS}
            onChange={onStartTimeChange}
            required
            disabled={saving}
          />
        </div>
        <div className={styles.field}>
          <label className={styles.label} htmlFor="new-event-meeting">
            Heure de RDV
          </label>
          <PlanningTimeSelect
            id="new-event-meeting"
            value={meetingTime}
            options={START_TIME_OPTIONS}
            onChange={onMeetingTimeChange}
            required
            disabled={saving}
          />
        </div>
      </div>
    );
  }

  return (
    <div className={styles.grid2}>
      <div className={styles.field}>
        <label className={styles.label} htmlFor="new-event-start">
          Début
        </label>
        <PlanningTimeSelect
          id="new-event-start"
          value={startTime}
          options={START_TIME_OPTIONS}
          onChange={onStartTimeChange}
          required
          disabled={saving}
        />
      </div>
      <div className={styles.field}>
        <label className={styles.label} htmlFor="new-event-end">
          Fin
        </label>
        <PlanningTimeSelect
          id="new-event-end"
          value={endTime}
          options={END_TIME_OPTIONS}
          onChange={onEndTimeChange}
          required
          disabled={saving}
        />
      </div>
    </div>
  );
}
