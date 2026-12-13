import {
  doc,
  getDocs,
  limit,
  orderBy,
  query,
  serverTimestamp,
  type Transaction,
  type WriteBatch,
} from "firebase/firestore";
import { FeePaymentEventTypes, Fields } from "./constants";
import { paymentEventsCol } from "./feeRefs";
import { parsePaymentEvent, type FeePaymentEventRecord } from "./feeTypes";

export function paymentEventPayload(params: {
  type: string;
  deltaCents: number;
  amountPaidCentsBefore: number;
  amountPaidCentsAfter: number;
  statusAfter: string;
  actorUid: string;
  offlineMethod?: string | null;
  paidVia?: string | null;
  paymentProvider?: string | null;
  externalPaymentId?: string | null;
  sessionId?: string | null;
  aidId?: string | null;
  aidLabel?: string | null;
  aidAmountCents?: number | null;
  note?: string | null;
}): Record<string, unknown> {
  const payload: Record<string, unknown> = {
    [Fields.type]: params.type,
    [Fields.deltaCents]: params.deltaCents,
    [Fields.amountPaidCentsBefore]: params.amountPaidCentsBefore,
    [Fields.amountPaidCentsAfter]: params.amountPaidCentsAfter,
    [Fields.statusAfter]: params.statusAfter,
    [Fields.actorUid]: params.actorUid,
    [Fields.createdAt]: serverTimestamp(),
  };
  if (params.offlineMethod) payload[Fields.offlineMethod] = params.offlineMethod;
  if (params.paidVia) payload[Fields.paidVia] = params.paidVia;
  if (params.paymentProvider) {
    payload[Fields.paymentProvider] = params.paymentProvider;
  }
  if (params.externalPaymentId) {
    payload[Fields.externalPaymentId] = params.externalPaymentId;
  }
  if (params.sessionId) payload[Fields.sessionId] = params.sessionId;
  if (params.aidId) payload[Fields.aidId] = params.aidId;
  if (params.aidLabel) payload[Fields.aidLabel] = params.aidLabel;
  if (params.aidAmountCents != null) {
    payload[Fields.aidAmountCents] = params.aidAmountCents;
  }
  if (params.note?.trim()) payload[Fields.note] = params.note.trim();
  return payload;
}

export function appendPaymentEvent(
  batch: WriteBatch | Transaction,
  clubId: string,
  seasonId: string,
  memberId: string,
  payload: Record<string, unknown>,
): void {
  const eventRef = doc(paymentEventsCol(clubId, seasonId, memberId));
  if ("commit" in batch) batch.set(eventRef, payload);
  else batch.set(eventRef, payload);
}

/** Charge l’historique des transactions d’une fiche (plus récent d’abord). */
export async function listPaymentEvents(params: {
  clubId: string;
  seasonId: string;
  memberId: string;
  limitCount?: number;
}): Promise<FeePaymentEventRecord[]> {
  const { clubId, seasonId, memberId, limitCount = 50 } = params;
  const snap = await getDocs(
    query(
      paymentEventsCol(clubId, seasonId, memberId),
      orderBy(Fields.createdAt, "desc"),
      limit(limitCount),
    ),
  );
  return snap.docs.map((eventDoc) =>
    parsePaymentEvent(
      eventDoc.id,
      eventDoc.data() as Record<string, unknown>,
    ),
  );
}

/** Libellé UI d’un type d’événement ledger. */
export function feePaymentEventTitle(type: string): string {
  switch (type) {
    case FeePaymentEventTypes.offlineCredit:
      return "Paiement hors-ligne";
    case FeePaymentEventTypes.cardCredit:
      return "Paiement CB";
    case FeePaymentEventTypes.adjustAbsolute:
      return "Correction du montant";
    case FeePaymentEventTypes.aidValidated:
      return "Aide validée";
    case FeePaymentEventTypes.aidRejected:
      return "Aide refusée";
    case FeePaymentEventTypes.markedPaid:
      return "Marqué payé";
    case FeePaymentEventTypes.exempted:
      return "Exonération";
    case FeePaymentEventTypes.unexempted:
      return "Fin d’exonération";
    default:
      return "Mouvement";
  }
}

/** Détail UI d’une ligne d’historique. */
export function feePaymentEventDetail(event: FeePaymentEventRecord): string {
  const formatEuros = (cents: number) =>
    new Intl.NumberFormat("fr-FR", {
      style: "currency",
      currency: "EUR",
    }).format(cents / 100);
  const signed = (cents: number) =>
    `${cents > 0 ? "+" : ""}${formatEuros(cents)}`;

  const parts: string[] = [];
  switch (event.type) {
    case FeePaymentEventTypes.offlineCredit:
      if (event.deltaCents !== 0) parts.push(signed(event.deltaCents));
      if (event.offlineMethod) {
        parts.push(feePaymentMethodLabelFromOffline(event.offlineMethod));
      }
      break;
    case FeePaymentEventTypes.cardCredit:
      if (event.deltaCents !== 0) parts.push(signed(event.deltaCents));
      if (event.paymentProvider === "stripe") parts.push("Stripe");
      else if (event.paymentProvider === "helloasso") parts.push("HelloAsso");
      else if (event.paymentProvider) parts.push(event.paymentProvider);
      break;
    case FeePaymentEventTypes.adjustAbsolute:
      parts.push(
        `Total payé : ${formatEuros(event.amountPaidCentsAfter)} (${signed(event.deltaCents)})`,
      );
      break;
    case FeePaymentEventTypes.aidValidated:
    case FeePaymentEventTypes.aidRejected:
      if (event.aidLabel?.trim()) parts.push(event.aidLabel.trim());
      if (event.aidAmountCents != null) {
        parts.push(formatEuros(event.aidAmountCents));
      }
      break;
    default:
      if (event.deltaCents !== 0) parts.push(signed(event.deltaCents));
  }
  if (event.note?.trim()) parts.push(event.note.trim());
  return parts.join(" · ");
}

export function feePaymentMethodLabelFromOffline(method: string): string {
  switch (method) {
    case "virement":
      return "Virement";
    case "cheque":
      return "Chèque";
    case "especes":
      return "Espèces";
    case "ancv":
      return "Chèques ANCV";
    case "cheques_vacances":
      return "Chèques-vacances";
    default:
      return method;
  }
}
