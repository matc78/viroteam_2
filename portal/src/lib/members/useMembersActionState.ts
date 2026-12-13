"use client";

import { useState } from "react";
import { useToast } from "@/components/ToastProvider";

/** Options d’une action membre exécutée via `runMemberAction`. */
type RunMemberActionOptions = {
  successMessage?: string;
  errorFallback: string;
  /** Si false, n’écrit pas dans actionError (toast erreur à la place). */
  surfaceErrorInPanel?: boolean;
};

/** Signature partagée d’exécution d’une action membre. */
export type RunMemberAction = (
  action: () => Promise<void>,
  options: RunMemberActionOptions,
) => Promise<boolean>;

/**
 * État partagé des actions de la page Membres : busy global, erreur
 * affichée dans le panneau / dialogue courant, et exécution standard
 * d’une action avec toast succès / erreur.
 */
export function useMembersActionState(): {
  busy: boolean;
  setBusy: (busy: boolean) => void;
  actionError: string | null;
  setActionError: (error: string | null) => void;
  /** Remet l’erreur d’action à zéro (changement de club, ouverture d’un dialogue). */
  resetActionError: () => void;
  runMemberAction: RunMemberAction;
} {
  const { showToast } = useToast();
  const [busy, setBusy] = useState(false);
  const [actionError, setActionError] = useState<string | null>(null);

  function resetActionError() {
    setActionError(null);
  }

  /**
   * Exécute une action membre avec busy / erreur / toast succès partagés.
   * Retourne true si l’action a réussi.
   */
  async function runMemberAction(
    action: () => Promise<void>,
    options: RunMemberActionOptions,
  ): Promise<boolean> {
    setBusy(true);
    setActionError(null);
    try {
      await action();
      if (options.successMessage) {
        showToast(options.successMessage, "success");
      }
      return true;
    } catch (err: unknown) {
      const message =
        err instanceof Error ? err.message : options.errorFallback;
      if (options.surfaceErrorInPanel === false) {
        showToast(message, "error");
      } else {
        setActionError(message);
      }
      return false;
    } finally {
      setBusy(false);
    }
  }

  return {
    busy,
    setBusy,
    actionError,
    setActionError,
    resetActionError,
    runMemberAction,
  };
}
