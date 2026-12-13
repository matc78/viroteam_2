import {
  deleteField,
  getDoc,
  getDocs,
  runTransaction,
  serverTimestamp,
} from "firebase/firestore";
import { getAppFirestore } from "./app";
import {
  FeeAidStatuses,
  FeePaidVia,
  FeePaymentEventTypes,
  Fields,
  MemberFeeStatuses,
  OfflinePaymentMethod,
  OfflinePaymentMethods,
} from "./constants";
import { memberFeesCol, memberFeeRef, currentUid } from "./feeRefs";
import {
  appendPaymentEvent,
  paymentEventPayload,
} from "./feeLedger";
import {
  amountDueCents,
  remainingCents,
  resolveMemberFeePaymentStatus,
  validatedAidsCents,
} from "./feeComputations";
import {
  parseMemberFee,
  type BulkOfflinePaymentResult,
  type FeeSeasonRecord,
  type MemberFeeRecord,
} from "./feeTypes";

/** Liste les fiches cotisation d’une saison. */
export async function listMemberFees(
  clubId: string,
  seasonId: string,
): Promise<MemberFeeRecord[]> {
  const snap = await getDocs(memberFeesCol(clubId, seasonId));
  return snap.docs.map((docSnap) =>
    parseMemberFee(docSnap.id, docSnap.data() as Record<string, unknown>),
  );
}

/** Charge une fiche cotisation membre. */
export async function getMemberFee(
  clubId: string,
  seasonId: string,
  memberId: string,
): Promise<MemberFeeRecord | null> {
  const snap = await getDoc(memberFeeRef(clubId, seasonId, memberId));
  if (!snap.exists()) return null;
  return parseMemberFee(snap.id, snap.data() as Record<string, unknown>);
}

/** Valide un paiement hors-ligne (chèque, espèces, …). */
export async function validateOfflinePayment(params: {
  clubId: string;
  seasonId: string;
  memberId: string;
  offlineMethod: OfflinePaymentMethod;
  amountCents: number;
  season: FeeSeasonRecord;
}): Promise<void> {
  const { clubId, seasonId, memberId, offlineMethod, amountCents, season } =
    params;
  if (amountCents < 0) throw new Error("Montant invalide");
  if (!OfflinePaymentMethods.includes(offlineMethod)) {
    throw new Error("Moyen hors-ligne inconnu");
  }

  const feeRef = memberFeeRef(clubId, seasonId, memberId);
  const uid = currentUid();
  // Transaction : le montant déjà payé est relu au commit, deux validations
  // simultanées ne s'écrasent plus.
  await runTransaction(getAppFirestore(), async (tx) => {
    const snap = await tx.get(feeRef);
    if (!snap.exists()) throw new Error("Fiche cotisation introuvable");
    const fee = parseMemberFee(snap.id, snap.data() as Record<string, unknown>);
    if (!fee.tierId) {
      throw new Error("Aucune cotisation assignée pour ce membre");
    }
    if (fee.status === MemberFeeStatuses.exonere) {
      throw new Error("Membre exonéré — paiement impossible");
    }

    const newPaid = fee.amountPaidCents + amountCents;
    const resolution = resolveMemberFeePaymentStatus({
      isExempt: false,
      dueCents: amountDueCents(fee, season),
      amountPaidCents: newPaid,
      validatedAidsCents: validatedAidsCents(fee),
      hasPendingAids: fee.aids.some(
        (aid) => aid.status === FeeAidStatuses.pendingProof,
      ),
    });

    tx.update(feeRef, {
      [Fields.amountPaidCents]: newPaid,
      [Fields.offlineMethod]: offlineMethod,
      [Fields.paidVia]: FeePaidVia.offline,
      [Fields.feeStatus]: resolution.statusValue,
      ...(resolution.isFullyPaid
        ? { [Fields.paidAt]: serverTimestamp() }
        : resolution.clearPaidAt
          ? { [Fields.paidAt]: deleteField() }
          : {}),
      [Fields.markedBy]: uid,
      [Fields.updatedAt]: serverTimestamp(),
    });

    if (amountCents > 0) {
      appendPaymentEvent(
        tx,
        clubId,
        seasonId,
        memberId,
        paymentEventPayload({
          type: FeePaymentEventTypes.offlineCredit,
          deltaCents: amountCents,
          amountPaidCentsBefore: fee.amountPaidCents,
          amountPaidCentsAfter: newPaid,
          statusAfter: resolution.statusValue,
          actorUid: uid,
          offlineMethod,
          paidVia: FeePaidVia.offline,
        }),
      );
    }
  });
}

/** Pose le montant déjà encaissé (absolu) et recalcule le statut. */
export async function adjustMemberFeePaidAmount(params: {
  clubId: string;
  seasonId: string;
  memberId: string;
  amountPaidCents: number;
  season: FeeSeasonRecord;
  note?: string | null;
}): Promise<void> {
  const { clubId, seasonId, memberId, amountPaidCents, season, note } = params;
  if (amountPaidCents < 0) throw new Error("Montant invalide");

  const feeRef = memberFeeRef(clubId, seasonId, memberId);
  const uid = currentUid();
  await runTransaction(getAppFirestore(), async (tx) => {
    const snap = await tx.get(feeRef);
    if (!snap.exists()) throw new Error("Fiche cotisation introuvable");

    const fee = parseMemberFee(snap.id, snap.data() as Record<string, unknown>);
    if (fee.status === MemberFeeStatuses.exonere) {
      throw new Error("Membre exonéré — ajustement impossible");
    }
    if (!fee.tierId) {
      throw new Error("Aucune cotisation assignée pour ce membre");
    }

    const resolution = resolveMemberFeePaymentStatus({
      isExempt: false,
      dueCents: amountDueCents(fee, season),
      amountPaidCents,
      validatedAidsCents: validatedAidsCents(fee),
      hasPendingAids: fee.aids.some(
        (aid) => aid.status === FeeAidStatuses.pendingProof,
      ),
    });

    const payload: Record<string, unknown> = {
      [Fields.amountPaidCents]: amountPaidCents,
      [Fields.feeStatus]: resolution.statusValue,
      [Fields.markedBy]: uid,
      [Fields.updatedAt]: serverTimestamp(),
      ...(resolution.isFullyPaid
        ? { [Fields.paidAt]: serverTimestamp() }
        : resolution.clearPaidAt
          ? { [Fields.paidAt]: deleteField() }
          : {}),
    };

    if (amountPaidCents === 0) {
      payload[Fields.paidVia] = deleteField();
      payload[Fields.offlineMethod] = deleteField();
      payload[Fields.paymentProvider] = deleteField();
    } else if (amountPaidCents !== fee.amountPaidCents) {
      payload[Fields.paidVia] = FeePaidVia.manual;
      payload[Fields.offlineMethod] = deleteField();
      payload[Fields.paymentProvider] = deleteField();
    }

    const trimmedNote = note?.trim();
    if (trimmedNote) {
      const previousRaw = (snap.data() as Record<string, unknown>)[
        Fields.notesAdmin
      ];
      const previous =
        typeof previousRaw === "string" ? previousRaw.trim() : "";
      payload[Fields.notesAdmin] = previous
        ? `${previous}\n${trimmedNote}`
        : trimmedNote;
    }

    tx.update(feeRef, payload);

    if (amountPaidCents !== fee.amountPaidCents) {
      appendPaymentEvent(
        tx,
        clubId,
        seasonId,
        memberId,
        paymentEventPayload({
          type: FeePaymentEventTypes.adjustAbsolute,
          deltaCents: amountPaidCents - fee.amountPaidCents,
          amountPaidCentsBefore: fee.amountPaidCents,
          amountPaidCentsAfter: amountPaidCents,
          statusAfter: resolution.statusValue,
          actorUid: uid,
          paidVia: amountPaidCents === 0 ? null : FeePaidVia.manual,
          note: trimmedNote,
        }),
      );
    }

  });
}

/**
 * Enregistre le reste dû pour chaque membre, avec le même moyen hors-ligne.
 * Ignore sans fiche, sans palier, exonérés, ou déjà soldés.
 */
export async function bulkValidateOfflinePayments(params: {
  clubId: string;
  seasonId: string;
  season: FeeSeasonRecord;
  offlineMethod: OfflinePaymentMethod;
  memberIds: string[];
}): Promise<BulkOfflinePaymentResult> {
  const { clubId, seasonId, season, offlineMethod, memberIds } = params;
  if (!OfflinePaymentMethods.includes(offlineMethod)) {
    throw new Error("Moyen hors-ligne inconnu");
  }

  let applied = 0;
  let skipped = 0;
  const uniqueIds = [...new Set(memberIds)];

  for (const memberId of uniqueIds) {
    const fee = await getMemberFee(clubId, seasonId, memberId);
    if (
      !fee ||
      !fee.tierId ||
      fee.status === MemberFeeStatuses.exonere ||
      fee.status === MemberFeeStatuses.paye
    ) {
      skipped += 1;
      continue;
    }
    const remaining = remainingCents(fee, season);
    if (remaining <= 0) {
      skipped += 1;
      continue;
    }
    await validateOfflinePayment({
      clubId,
      seasonId,
      memberId,
      offlineMethod,
      amountCents: remaining,
      season,
    });
    applied += 1;
  }

  return { applied, skipped };
}
