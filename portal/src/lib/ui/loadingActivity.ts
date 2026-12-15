"use client";

import { createContext, useContext, useEffect } from "react";

/**
 * Inscrit une activité de chargement ; renvoie la fonction qui la retire.
 * Fourni par `PageLoadProvider`, qui allume la pastille « Chargement… » du bas
 * de l’écran tant qu’au moins une activité est inscrite.
 */
export type RegisterLoadingActivity = () => () => void;

/** Registre des chargements en cours (`null` hors `PageLoadProvider`). */
export const LoadingActivityContext =
  createContext<RegisterLoadingActivity | null>(null);

/**
 * Signale un chargement en cours tant que `active` est vrai : la pastille de
 * chargement de bas de page s’affiche (après un court délai anti-flash), puis
 * « Prêt » à la fin. Sans effet hors `PageLoadProvider` (tests, rendu isolé).
 * Vit dans `lib/` pour que les hooks de données (`useAsyncClubResource`…)
 * puissent l’utiliser sans dépendre des composants.
 */
export function useLoadingActivity(active: boolean): void {
  const register = useContext(LoadingActivityContext);

  useEffect(() => {
    if (!active || !register) return;
    return register();
  }, [active, register]);
}
