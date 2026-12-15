"use client";

import { Button } from "@/components/ui/Button";
import { lineupCopy } from "@/lib/copy/lineupCopy";
import { LineupDialogShell } from "./LineupDialogShell";
import styles from "./LineupDialog.module.css";

type LineupLeaveDialogProps = {
  /** Écriture de ma compo en cours : les boutons sont inactifs. */
  submitting: boolean;
  /** Soumet ma compo puis quitte la page (reste ouverte si l'écriture échoue). */
  onSubmitAndLeave: () => void;
  /** Quitte la page sans soumettre (brouillon perdu). */
  onDiscardAndLeave: () => void;
  /** Reste sur la page. */
  onClose: () => void;
};

/**
 * Confirmation avant de quitter la page Compo avec des changements non
 * soumis : soumettre et partir, partir sans enregistrer ou rester.
 */
export function LineupLeaveDialog({
  submitting,
  onSubmitAndLeave,
  onDiscardAndLeave,
  onClose,
}: LineupLeaveDialogProps) {
  return (
    <LineupDialogShell title={lineupCopy.leaveConfirmTitle} onClose={onClose} size="wide">
      <p className={styles.text}>{lineupCopy.leaveConfirmBody}</p>
      <div className={`${styles.actions} ${styles.actionsCentered}`}>
        <Button onClick={onClose} disabled={submitting}>
          {lineupCopy.leaveStayAction}
        </Button>
        <Button onClick={onDiscardAndLeave} disabled={submitting}>
          {lineupCopy.leaveDiscardAction}
        </Button>
        <Button variant="primary" onClick={onSubmitAndLeave} disabled={submitting} aria-busy={submitting}>
          {lineupCopy.leaveSubmitAction}
        </Button>
      </div>
    </LineupDialogShell>
  );
}
