"use client";

import { Button } from "@/components/ui/Button";
import { CountBadge } from "@/components/ui/CountBadge";
import { Icon } from "@/components/ui/icons";
import { lineupCopy } from "@/lib/copy/lineupCopy";
import styles from "./page.module.css";

type LineupActionBarProps = {
  /** Libellé de la formation courante, `null` si le sport n'en propose qu'une (ou volley). */
  formationLabel: string | null;
  /** Nombre de compos enregistrées de l'équipe (pastille). */
  savedCount: number;
  /** `true` si personne n'est placé : la gomme est inactive. */
  empty: boolean;
  onFormation: () => void;
  onSavedLineups: () => void;
  onSave: () => void;
  onClear: () => void;
};

/**
 * Outils de mon onglet (miroir des icônes de l'app) : formation, compos
 * enregistrées avec compteur, enregistrer, et gomme discrète qui vide le
 * terrain.
 */
export function LineupActionBar({
  formationLabel,
  savedCount,
  empty,
  onFormation,
  onSavedLineups,
  onSave,
  onClear,
}: LineupActionBarProps) {
  return (
    <div className={styles.actionBar}>
      {formationLabel === null ? null : (
        <Button size="sm" onClick={onFormation} aria-label={lineupCopy.formationSemantics(formationLabel)}>
          {formationLabel}
          <Icon name="chevronDown" size={16} />
        </Button>
      )}
      <Button
        size="sm"
        onClick={onSavedLineups}
        aria-label={savedCount > 0 ? `${lineupCopy.savedLineupsAction}, ${savedCount}` : undefined}
      >
        {lineupCopy.savedLineupsAction}
        <CountBadge count={savedCount} />
      </Button>
      <Button size="sm" onClick={onSave} aria-label={lineupCopy.saveTooltip}>
        {lineupCopy.saveConfirm}
      </Button>
      <button
        type="button"
        className={styles.eraser}
        onClick={onClear}
        disabled={empty}
        aria-label={lineupCopy.clearTooltip}
        title={lineupCopy.clearTooltip}
      >
        <Icon name="eraser" size={20} />
      </button>
    </div>
  );
}
