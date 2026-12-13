"use client";

import styles from "./PlanningNewEventDialog.module.css";
import { ConvocationChecklist } from "./ConvocationChecklist";
import { convocationsCopy } from "@/lib/copy/convocationsCopy";
import type { ConvocationChecklistItem } from "./ConvocationChecklist";

/** Sélecteur « Domicile ou extérieur » (matchs). */
export function NewEventVenueField({
  matchVenue,
  saving,
  onVenueChange,
}: {
  matchVenue: "home" | "away";
  saving: boolean;
  onVenueChange: (venue: "home" | "away") => void;
}) {
  return (
    <div className={styles.section}>
      <span className={styles.label}>Domicile ou extérieur</span>
      <div
        className={styles.venueRow}
        role="group"
        aria-label="Lieu du match"
      >
        <button
          type="button"
          className={styles.venueChip}
          data-active={matchVenue === "home" ? "true" : "false"}
          aria-pressed={matchVenue === "home"}
          onClick={() => onVenueChange("home")}
          disabled={saving}
        >
          Domicile
        </button>
        <button
          type="button"
          className={styles.venueChip}
          data-active={matchVenue === "away" ? "true" : "false"}
          aria-pressed={matchVenue === "away"}
          onClick={() => onVenueChange("away")}
          disabled={saving}
        >
          Extérieur
        </button>
      </div>
    </div>
  );
}

/** Checklist des convoqués (matchs avec effectif). */
export function NewEventConvocationsField({
  matchRosterItems,
  matchCheckedKeys,
  saving,
  error,
  onChange,
}: {
  matchRosterItems: ConvocationChecklistItem[];
  matchCheckedKeys: Set<string>;
  saving: boolean;
  error: string | null;
  onChange: (nextCheckedKeys: Set<string>) => void;
}) {
  return (
    <ConvocationChecklist
      idPrefix="new-event-convocation"
      items={matchRosterItems}
      checkedKeys={matchCheckedKeys}
      onChange={onChange}
      legend={convocationsCopy.createLegend}
      hint={convocationsCopy.createHint}
      emptyLabel={convocationsCopy.createEmptyRoster}
      disabled={saving}
      errorId="new-event-error"
      invalid={error === convocationsCopy.createNoneChecked}
    />
  );
}
