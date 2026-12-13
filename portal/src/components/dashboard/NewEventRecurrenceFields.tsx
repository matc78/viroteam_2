"use client";

import styles from "./PlanningNewEventDialog.module.css";
import { toDateInputValue } from "./PlanningNewEventDialogHelpers";

/** Bloc récurrence hebdomadaire (entraînements) avec fin de saison. */
export function NewEventRecurrenceFields({
  day,
  isRecurring,
  recurrenceEndDate,
  saving,
  onRecurringChange,
  onRecurrenceEndChange,
}: {
  day: Date;
  isRecurring: boolean;
  recurrenceEndDate: string;
  saving: boolean;
  onRecurringChange: (checked: boolean) => void;
  onRecurrenceEndChange: (value: string) => void;
}) {
  return (
    <div className={styles.recurrenceBlock}>
      <label className={styles.recurrenceToggle}>
        <input
          type="checkbox"
          checked={isRecurring}
          onChange={(changeEvent) =>
            onRecurringChange(changeEvent.target.checked)
          }
          disabled={saving}
        />
        <span>Récurrence hebdomadaire</span>
      </label>
      {isRecurring ? (
        <div className={styles.field}>
          <label
            className={styles.label}
            htmlFor="new-event-recurrence-end"
          >
            Fin de saison
          </label>
          <input
            id="new-event-recurrence-end"
            type="date"
            className={styles.input}
            value={recurrenceEndDate}
            min={toDateInputValue(day)}
            onChange={(changeEvent) =>
              onRecurrenceEndChange(changeEvent.target.value)
            }
            required
            disabled={saving}
          />
          <p className={styles.hint}>
            Par défaut : fin de saison du club (modifiable dans
            Cotisations).
          </p>
        </div>
      ) : null}
    </div>
  );
}

/** Bloc « Événement important » (rappel J-7). */
export function NewEventImportantReminderFields({
  importantReminder,
  saving,
  onImportantReminderChange,
}: {
  importantReminder: boolean;
  saving: boolean;
  onImportantReminderChange: (checked: boolean) => void;
}) {
  return (
    <div className={styles.recurrenceBlock}>
      <label className={styles.recurrenceToggle}>
        <input
          type="checkbox"
          checked={importantReminder}
          onChange={(changeEvent) =>
            onImportantReminderChange(changeEvent.target.checked)
          }
          disabled={saving}
        />
        <span>Événement important</span>
      </label>
      <p className={styles.hint}>
        Rappel 7 jours avant en plus, pour ceux qui n’ont pas répondu.
      </p>
    </div>
  );
}
