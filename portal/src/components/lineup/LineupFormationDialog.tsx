"use client";

import { Icon } from "@/components/ui/icons";
import { lineupCopy } from "@/lib/copy/lineupCopy";
import {
  formationLabel,
  formationSlotCount,
  lineupStandardStarters,
  type LineupFormation,
} from "@/lib/lineup/lineupFormations";
import { LineupDialogShell } from "./LineupDialogShell";
import styles from "./LineupDialog.module.css";

type LineupFormationDialogProps = {
  /** Formations proposées pour le sport du club. */
  formations: readonly LineupFormation[];
  /** Formation actuelle. */
  selectedId: string;
  /** Choix d'une formation (le dialog se ferme ensuite). */
  onSelect: (formation: LineupFormation) => void;
  /** Fermeture sans choix. */
  onClose: () => void;
};

/**
 * Dialog de choix de la formation (miroir de `LineupFormationSheet`) : une
 * ligne par formation, la courante cochée. L'effectif n'est rappelé que
 * s'il sort de l'habituel (foot à 8, rugby à 7…).
 */
export function LineupFormationDialog({ formations, selectedId, onSelect, onClose }: LineupFormationDialogProps) {
  const standardStarters = formations.length === 0 ? null : lineupStandardStarters(formations[0].sport);
  return (
    <LineupDialogShell title={lineupCopy.formationSheetTitle} onClose={onClose}>
      <div className={styles.options} role="radiogroup" aria-label={lineupCopy.formationSheetTitle}>
        {formations.map((formation) => {
          const selected = formation.id === selectedId;
          const slotCount = formationSlotCount(formation);
          return (
            <button
              key={formation.id}
              type="button"
              role="radio"
              aria-checked={selected}
              className={styles.option}
              onClick={() => {
                onSelect(formation);
                onClose();
              }}
            >
              <span className={styles.optionText}>
                <span className={styles.optionLabel}>{formationLabel(formation)}</span>
                {slotCount === standardStarters ? null : (
                  <span className={styles.optionHint}>{lineupCopy.formationStarters(slotCount)}</span>
                )}
              </span>
              {selected ? <Icon name="check" size={18} className={styles.optionCheck} /> : null}
            </button>
          );
        })}
      </div>
    </LineupDialogShell>
  );
}
