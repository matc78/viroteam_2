"use client";

import { useState, type FormEvent } from "react";
import { Button } from "@/components/ui/Button";
import { lineupCopy } from "@/lib/copy/lineupCopy";
import { LINEUP_NAME_MAX_LENGTH, findLineupByName, isValidLineupName } from "@/lib/lineup/lineupDialogs";
import type { SavedLineup } from "@/lib/lineup/lineupTypes";
import { LineupDialogShell } from "./LineupDialogShell";
import styles from "./LineupDialog.module.css";

type LineupSaveDialogProps = {
  /** Préremplissage (nom de la compo dont la mienne est partie). */
  initialName?: string;
  /** Compos déjà enregistrées de l'équipe : un nom déjà pris demande confirmation d'écraser. */
  existingLineups: readonly SavedLineup[];
  /** Enregistre sous le nom saisi (trimé, 1..40 caractères) ; rejette en cas d'échec. */
  onSave: (name: string) => Promise<void>;
  /** Fermeture (annulation ou enregistrement réussi). */
  onClose: () => void;
};

/**
 * Dialog « Enregistrer la compo » (miroir de `LineupSaveSheet`) : un nom de
 * 1 à 40 caractères ; s'il existe déjà dans l'équipe, une confirmation
 * d'écrasement précède l'enregistrement. Un nom invalide n'atteint jamais `onSave`.
 */
export function LineupSaveDialog({ initialName = "", existingLineups, onSave, onClose }: LineupSaveDialogProps) {
  const [name, setName] = useState(initialName);
  const [error, setError] = useState<string | null>(null);
  const [confirmingOverwrite, setConfirmingOverwrite] = useState(false);
  const [saving, setSaving] = useState(false);
  // Retour de la confirmation d'écrasement : le champ est remonté, il reprend le focus.
  const [returnedFromConfirm, setReturnedFromConfirm] = useState(false);

  async function save(trimmed: string) {
    setSaving(true);
    setError(null);
    try {
      await onSave(trimmed);
      onClose();
    } catch {
      setSaving(false);
      setReturnedFromConfirm(true);
      setConfirmingOverwrite(false);
      setError(lineupCopy.saveFailed);
    }
  }

  function handleSubmit(event: FormEvent) {
    event.preventDefault();
    if (saving) return;
    const trimmed = name.trim();
    if (!isValidLineupName(trimmed)) {
      setError(trimmed.length === 0 ? lineupCopy.saveNameEmpty : lineupCopy.saveNameTooLong);
      return;
    }
    if (findLineupByName(existingLineups, trimmed) !== null) {
      setError(null);
      setConfirmingOverwrite(true);
      return;
    }
    void save(trimmed);
  }

  if (confirmingOverwrite) {
    const trimmed = name.trim();
    return (
      <LineupDialogShell title={lineupCopy.saveSheetTitle} onClose={onClose}>
        <p className={styles.text} role="alert">
          {lineupCopy.saveOverwriteConfirm(findLineupByName(existingLineups, trimmed)?.name ?? trimmed)}
        </p>
        <div className={styles.actions}>
          <Button
            autoFocus
            disabled={saving}
            onClick={() => {
              setReturnedFromConfirm(true);
              setConfirmingOverwrite(false);
            }}
          >
            {lineupCopy.cancelAction}
          </Button>
          <Button variant="danger" disabled={saving} onClick={() => void save(trimmed)}>
            {lineupCopy.saveOverwriteAction}
          </Button>
        </div>
      </LineupDialogShell>
    );
  }

  return (
    <LineupDialogShell title={lineupCopy.saveSheetTitle} onClose={onClose}>
      <form className={styles.field} onSubmit={handleSubmit} noValidate>
        <label htmlFor="lineup-save-name">{lineupCopy.saveNameLabel}</label>
        <input
          id="lineup-save-name"
          value={name}
          maxLength={LINEUP_NAME_MAX_LENGTH}
          autoFocus={returnedFromConfirm}
          autoComplete="off"
          aria-invalid={error === null ? undefined : true}
          aria-describedby={error === null ? undefined : "lineup-save-error"}
          disabled={saving}
          onChange={(event) => {
            setName(event.target.value);
            setError(null);
          }}
        />
        {error === null ? null : (
          <p id="lineup-save-error" className={styles.error} role="alert">
            {error}
          </p>
        )}
        <div className={styles.actions}>
          <Button type="submit" variant="primary" disabled={saving}>
            {lineupCopy.saveConfirm}
          </Button>
        </div>
      </form>
    </LineupDialogShell>
  );
}
