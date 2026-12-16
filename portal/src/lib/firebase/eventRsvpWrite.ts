import { doc, getDoc, serverTimestamp, updateDoc } from "firebase/firestore";
import { getAppFirestore, getFirebaseAuth } from "./app";
import { Collections, Fields } from "./constants";

/** Réponse RSVP écrite côté client. */
export type EventRsvpValue = "yes" | "maybe" | "no";

/**
 * True si le compte connecté peut tenter une écriture Firestore directe
 * (comme l’app) pour sa propre réponse. Parent / staff pour un autre
 * membre → false (callable obligatoire).
 *
 * Les rules `isEventAudience` sont plus strictes que la callable : un
 * `permission-denied` doit retomber sur `setEventRsvp`.
 */
export function shouldWriteOwnRsvpDirectly(
  authUid: string | null | undefined,
  memberId: string,
): boolean {
  const uid = String(authUid ?? "").trim();
  const target = String(memberId ?? "").trim();
  return uid.length > 0 && uid === target;
}

/** True si Firestore a refusé l’écriture (`permission-denied`). */
export function isFirestorePermissionDenied(error: unknown): boolean {
  return (error as { code?: string })?.code === "permission-denied";
}

/**
 * True si [uid] a déjà une première réponse ou une réponse donnée. Une réponse
 * antérieure à `rsvpFirstAt` n’en reçoit pas : on n’invente pas une première
 * réponse tardive (le repli `rsvpUpdatedAt` reste valable).
 */
export function hasAnsweredBefore(
  eventData: Record<string, unknown> | undefined,
  uid: string,
): boolean {
  return [Fields.rsvpFirstAt, Fields.rsvp].some((field) => {
    const map = eventData?.[field] as Record<string, unknown> | null | undefined;
    return map != null && typeof map === "object" && map[uid] != null;
  });
}

/**
 * Patch d’écriture directe d’un RSVP : réponse, dernière modification et, à la
 * première réponse seulement (`hasAnsweredBefore` faux), `rsvpFirstAt`, jamais
 * avec `none`.
 */
export function buildOwnRsvpPatch(
  uid: string,
  value: EventRsvpValue,
  hasAnsweredBefore: boolean,
): Record<string, unknown> {
  const writeFirstAt = !hasAnsweredBefore && (value as string) !== "none";
  return {
    [`${Fields.rsvp}.${uid}`]: value,
    [`${Fields.rsvpUpdatedAt}.${uid}`]: serverTimestamp(),
    ...(writeFirstAt ? { [`${Fields.rsvpFirstAt}.${uid}`]: serverTimestamp() } : {}),
  };
}

/**
 * Écrit [patch] ; si Firestore refuse (`permission-denied`) alors que
 * `rsvpFirstAt` y figure (événement lu périmé), retente une fois sans lui pour
 * ne pas perdre la réponse.
 */
export async function writeRsvpPatchWithFirstAtFallback(
  patch: Record<string, unknown>,
  uid: string,
  write: (patch: Record<string, unknown>) => Promise<void>,
): Promise<void> {
  const firstAtKey = `${Fields.rsvpFirstAt}.${uid}`;
  try {
    await write(patch);
  } catch (error) {
    if (!isFirestorePermissionDenied(error) || !(firstAtKey in patch)) throw error;
    const { [firstAtKey]: _omitted, ...withoutFirstAt } = patch;
    void _omitted;
    await write(withoutFirstAt);
  }
}

/**
 * Enregistre le RSVP du compte connecté en écriture Firestore directe
 * (clés `rsvp` / `rsvpUpdatedAt` de son uid, et `rsvpFirstAt` à la première
 * réponse), aligné sur l’app.
 */
export async function updateOwnEventRsvp(params: {
  clubId: string;
  eventId: string;
  memberId: string;
  value: EventRsvpValue;
}): Promise<void> {
  const uid = getFirebaseAuth().currentUser?.uid ?? null;
  if (!shouldWriteOwnRsvpDirectly(uid, params.memberId)) {
    throw new Error("RSVP direct réservé à sa propre fiche");
  }
  const eventRef = doc(
    getAppFirestore(),
    Collections.clubs,
    params.clubId,
    Collections.events,
    params.eventId,
  );
  const eventSnap = await getDoc(eventRef);
  const patch = buildOwnRsvpPatch(
    uid as string,
    params.value,
    hasAnsweredBefore(eventSnap.data(), uid as string),
  );
  await writeRsvpPatchWithFirstAtFallback(patch, uid as string, (data) =>
    updateDoc(eventRef, data),
  );
}
