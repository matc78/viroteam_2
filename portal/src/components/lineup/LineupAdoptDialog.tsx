"use client";

import { Button } from "@/components/ui/Button";
import { lineupCopy } from "@/lib/copy/lineupCopy";
import { LineupDialogShell } from "./LineupDialogShell";
import styles from "./LineupDialog.module.css";

type LineupAdoptDialogProps = {
  /** Remplace ma compo en cours par la proposition du collègue. */
  onConfirm: () => void;
  /** Fermeture sans rien remplacer. */
  onClose: () => void;
};

/**
 * Confirmation avant de partir de la compo d'un collègue quand la mienne a
 * des changements non soumis (miroir de la confirmation de l'app).
 */
export function LineupAdoptDialog({ onConfirm, onClose }: LineupAdoptDialogProps) {
  return (
    <LineupDialogShell title={lineupCopy.adoptConfirmTitle} onClose={onClose}>
      <p className={styles.text}>{lineupCopy.adoptConfirmBody}</p>
      <div className={styles.actions}>
        <Button onClick={onClose}>{lineupCopy.cancelAction}</Button>
        <Button
          variant="primary"
          onClick={() => {
            onConfirm();
            onClose();
          }}
        >
          {lineupCopy.adoptConfirmAction}
        </Button>
      </div>
    </LineupDialogShell>
  );
}
