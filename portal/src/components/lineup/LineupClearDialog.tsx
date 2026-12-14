"use client";

import { Button } from "@/components/ui/Button";
import { lineupCopy } from "@/lib/copy/lineupCopy";
import { lineupBrowserStorage, setSkipClearConfirm } from "@/lib/lineup/lineupDialogs";
import { LineupDialogShell } from "./LineupDialogShell";
import styles from "./LineupDialog.module.css";

type LineupClearDialogProps = {
  /** Efface la compo ; `skipNext` = « ne plus demander » (déjà mémorisé par le dialog). */
  onConfirm: (skipNext: boolean) => void;
  /** Fermeture sans effacer. */
  onClose: () => void;
};

/**
 * Confirmation avant d'effacer la compo : « Effacer » ou « Effacer, ne plus
 * demander » (mémorisé dans `localStorage`, `viro.lineup.skipClearConfirm`,
 * lu par l'écran pour court-circuiter ce dialog).
 */
export function LineupClearDialog({ onConfirm, onClose }: LineupClearDialogProps) {
  function confirm(skipNext: boolean) {
    if (skipNext) setSkipClearConfirm(lineupBrowserStorage());
    onConfirm(skipNext);
    onClose();
  }

  return (
    <LineupDialogShell title={lineupCopy.clearConfirmTitle} onClose={onClose}>
      <p className={styles.text}>{lineupCopy.clearConfirmBody}</p>
      <div className={styles.actions}>
        <Button onClick={onClose}>{lineupCopy.cancelAction}</Button>
        <Button onClick={() => confirm(true)}>{lineupCopy.clearDontAskAction}</Button>
        <Button variant="danger" onClick={() => confirm(false)}>
          {lineupCopy.clearConfirmAction}
        </Button>
      </div>
    </LineupDialogShell>
  );
}
