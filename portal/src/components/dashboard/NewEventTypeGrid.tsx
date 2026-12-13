"use client";

import { eventTypeLabel, type EventType } from "@/lib/firebase/eventService";
import styles from "./PlanningNewEventDialog.module.css";
import { EVENT_TYPES, TYPE_TONE } from "./PlanningNewEventDialogHelpers";

/** Grille de sélection du type d'événement. */
export function NewEventTypeGrid({
  type,
  saving,
  onTypeChange,
}: {
  type: EventType;
  saving: boolean;
  onTypeChange: (nextType: EventType) => void;
}) {
  return (
    <div className={styles.section}>
      <span className={styles.label}>Type</span>
      <div
        className={styles.typeGrid}
        role="group"
        aria-label="Type d'événement"
      >
        {EVENT_TYPES.map((eventType) => (
          <button
            key={eventType}
            type="button"
            className={styles.typeChip}
            data-tone={TYPE_TONE[eventType]}
            data-active={type === eventType ? "true" : "false"}
            aria-pressed={type === eventType}
            onClick={() => onTypeChange(eventType)}
            disabled={saving}
          >
            {eventTypeLabel(eventType)}
          </button>
        ))}
      </div>
    </div>
  );
}
