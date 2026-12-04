import { doc, serverTimestamp, updateDoc } from "firebase/firestore";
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
 * Enregistre le RSVP du compte connecté en écriture Firestore directe
 * (clés `rsvp` / `rsvpUpdatedAt` de son uid), aligné sur l’app.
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
  await updateDoc(eventRef, {
    [`${Fields.rsvp}.${uid}`]: params.value,
    [`${Fields.rsvpUpdatedAt}.${uid}`]: serverTimestamp(),
  });
}
