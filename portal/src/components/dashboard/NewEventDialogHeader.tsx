"use client";

import { formatDayHeading } from "@/lib/firebase/eventService";
import styles from "./PlanningNewEventDialog.module.css";

/** En-tête du dialog de création d'événement (titre, date, fermer). */
export function NewEventDialogHeader({
  day,
  onClose,
}: {
  day: Date;
  onClose: () => void;
}) {
  return (
    <header className={styles.header}>
      <div className={styles.headerText}>
        <p className={styles.eyebrow}>Nouvel événement</p>
        <h2 id="new-event-title" className={styles.title}>
          Créer un événement
        </h2>
        <span className={styles.dateChip}>{formatDayHeading(day)}</span>
      </div>
      <button
        type="button"
        className={styles.closeButton}
        onClick={onClose}
        aria-label="Fermer"
      >
        ×
      </button>
    </header>
  );
}
