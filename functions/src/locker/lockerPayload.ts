import { FieldValue } from "firebase-admin/firestore";

/** Retire les `undefined` (refusés par Firestore) ; seuls tableaux et objets simples sont parcourus (Date, Timestamp, sentinelles intacts). */
export function stripUndefined(value: unknown): unknown {
  if (Array.isArray(value)) return value.map(stripUndefined);
  if (value && typeof value === "object" && Object.getPrototypeOf(value) === Object.prototype) {
    return Object.fromEntries(
      Object.entries(value)
        .filter(([, v]) => v !== undefined)
        .map(([k, v]) => [k, stripUndefined(v)])
    );
  }
  return value;
}

/** Charge utile d'un document public/staff : données nettoyées + `computedAt` serveur (posé après nettoyage). */
export function buildLockerPayload(doc: object): FirebaseFirestore.DocumentData {
  return {
    ...(stripUndefined(doc) as Record<string, unknown>),
    computedAt: FieldValue.serverTimestamp(),
  };
}
