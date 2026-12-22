import type { DocumentData } from "firebase-admin/firestore";

/**
 * Marqueur de l'événement d'exemple créé pendant le guide de lancement du
 * club : aucune push, aucun rappel, aucune convocation, aucune stat.
 */
export const GUIDE_EXAMPLE_FIELD = "guideExample";

/** True seulement si le document porte `guideExample: true` (booléen strict). */
export function isGuideExampleEvent(data: DocumentData | undefined): boolean {
  return data?.[GUIDE_EXAMPLE_FIELD] === true;
}

/** Âge au-delà duquel un exemple oublié est purgé par le job planifié. */
export const GUIDE_EXAMPLE_MAX_AGE_MS = 24 * 60 * 60 * 1000;

/**
 * True si [data] est un exemple du guide créé avant `nowMs - 24 h`, ou sans
 * `createdAt` exploitable (purgé par prudence).
 */
export function isStaleGuideExample(data: DocumentData, nowMs: number): boolean {
  if (!isGuideExampleEvent(data)) return false;
  const createdAt = data.createdAt;
  const createdMs =
    createdAt && typeof createdAt.toMillis === "function"
      ? (createdAt.toMillis() as number)
      : null;
  if (createdMs == null) return true;
  return createdMs < nowMs - GUIDE_EXAMPLE_MAX_AGE_MS;
}
