"use client";

import type { ReactNode } from "react";
import { Icon } from "@/components/ui/icons";
import { lineupCopy } from "@/lib/copy/lineupCopy";
import { useDialogA11y } from "@/lib/ui/useDialogA11y";
import styles from "./LineupDialog.module.css";

type LineupDialogShellProps = {
  /** Titre du dialog (nom accessible compris). */
  title: string;
  /** Fermeture (croix, clic sur le fond, Escape). */
  onClose: () => void;
  /** Largeur du panneau : `wide` pour la liste des compos enregistrées. */
  size?: "narrow" | "wide";
  children: ReactNode;
};

/**
 * Coque commune des dialogs de la compo : fond cliquable, panneau modal
 * (`useDialogA11y` : focus, Tab cyclique, Escape), titre et croix de fermeture
 * (placée après le contenu dans le DOM, positionnée en haut à droite).
 */
export function LineupDialogShell({ title, onClose, size = "narrow", children }: LineupDialogShellProps) {
  const dialogRef = useDialogA11y({ onClose });
  return (
    <div className={styles.backdrop} onClick={onClose} role="presentation">
      <div
        ref={dialogRef}
        className={styles.panel}
        data-size={size}
        role="dialog"
        aria-modal="true"
        aria-label={title}
        onClick={(event) => event.stopPropagation()}
      >
        <h2 className={styles.title}>{title}</h2>
        {children}
        {/* Après le contenu : le focus initial du hook va au premier contrôle utile, pas à la croix. */}
        <button type="button" className={styles.close} aria-label={lineupCopy.closeTooltip} onClick={onClose}>
          <Icon name="close" size={18} />
        </button>
      </div>
    </div>
  );
}
