import {
  deleteField,
  runTransaction,
  serverTimestamp,
  Timestamp,
  writeBatch,
} from "firebase/firestore";
import { getAppFirestore } from "./app";
import {
  FeeAidStatuses,
  FeePaidVia,
  FeePaymentEventTypes,
  Fields,
  MemberFeeStatuses,
} from "./constants";
import { memberFeeRef, currentUid } from "./feeRefs";
import { appendPaymentEvent, paymentEventPayload } from "./feeLedger";
import {
  amountDueCents,
  amountDueCentsForTier,
  resolveMemberFeePaymentStatus,
  validatedAidsCents,
} from "./feeComputations";
import { getSeasonById } from "./feeSeasons";
import { getMemberFee } from "./feePayments";
import {
  FEE_STATUS_VALUES,
  parseMemberFee,
  type MemberFeeApplyChange,
  type FeeSeasonRecord,
} from "./feeTypes";

/** Valide ou refuse un justificatif d'aide. */
export async function setFeeAidStatus(params: {
  clubId: string;
  seasonId: string;
  memberId: string;
  aidId: string;
  aidStatus: typeof FeeAidStatuses.validated | typeof FeeAidStatuses.rejected;
  season: FeeSeasonRecord;
}): Promise<void> {
  const { clubId, seasonId, memberId, aidId, aidStatus, season } = params;
  if (
    aidStatus !== FeeAidStatuses.validated &&
    aidStatus !== FeeAidStatuses.rejected
  ) {
    throw new Error("Statut aide invalide");
  }

  const feeRef = memberFeeRef(clubId, seasonId, memberId);
  const uid = currentUid();
  await runTransaction(getAppFirestore(), async (tx) => {
    const snap = await tx.get(feeRef);
    if (!snap.exists()) throw new Error("Fiche cotisation introuvable");
    const fee = parseMemberFee(snap.id, snap.data() as Record<string, unknown>);

    const updatedAids = fee.aids.map((aid) => {
      if (aid.id !== aidId) return aid;
      return {
        ...aid,
        status: aidStatus,
        validatedBy: uid,
        validatedAt: new Date(),
      };
    });

    const validatedAids = updatedAids
      .filter((aid) => aid.status === FeeAidStatuses.validated)
      .reduce((sum, aid) => sum + aid.amountCents, 0);
    const hasPendingAids = updatedAids.some(
      (aid) => aid.status === FeeAidStatuses.pendingProof,
    );
    const resolution = resolveMemberFeePaymentStatus({
      isExempt: fee.status === MemberFeeStatuses.exonere,
      dueCents: amountDueCents(fee, season),
      amountPaidCents: fee.amountPaidCents,
      validatedAidsCents: validatedAids,
      hasPendingAids,
    });

    const touchedAid = fee.aids.find((aid) => aid.id === aidId);
    tx.update(feeRef, {
      [Fields.aids]: updatedAids.map((aid) => ({
        [Fields.id]: aid.id,
        [Fields.type]: aid.type,
        [Fields.label]: aid.label,
        [Fields.amountCents]: aid.amountCents,
        [Fields.status]: aid.status,
        ...(aid.promoCode ? { [Fields.promoCode]: aid.promoCode } : {}),
        ...(aid.validatedBy ? { [Fields.validatedBy]: aid.validatedBy } : {}),
        ...(aid.validatedAt
          ? { [Fields.validatedAt]: Timestamp.fromDate(aid.validatedAt) }
          : {}),
      })),
      [Fields.feeStatus]: resolution.statusValue,
      ...(resolution.isFullyPaid
        ? { [Fields.paidAt]: serverTimestamp() }
        : resolution.clearPaidAt
          ? { [Fields.paidAt]: deleteField() }
          : {}),
      [Fields.markedBy]: uid,
      [Fields.updatedAt]: serverTimestamp(),
    });

    if (touchedAid) {
      appendPaymentEvent(
        tx,
        clubId,
        seasonId,
        memberId,
        paymentEventPayload({
          type:
            aidStatus === FeeAidStatuses.validated
              ? FeePaymentEventTypes.aidValidated
              : FeePaymentEventTypes.aidRejected,
          deltaCents: 0,
          amountPaidCentsBefore: fee.amountPaidCents,
          amountPaidCentsAfter: fee.amountPaidCents,
          statusAfter: resolution.statusValue,
          actorUid: uid,
          aidId: touchedAid.id,
          aidLabel: touchedAid.label,
          aidAmountCents: touchedAid.amountCents,
        }),
      );
    }

  });
}

/**
 * Force le statut cotisation d’une fiche (actions bulk / admin).
 * La fiche `member_fees/{memberId}` doit déjà exister.
 */
export async function setMemberFeeStatus(params: {
  clubId: string;
  seasonId: string;
  memberId: string;
  status:
    | typeof MemberFeeStatuses.aPayer
    | typeof MemberFeeStatuses.partiel
    | typeof MemberFeeStatuses.paye
    | typeof MemberFeeStatuses.exonere;
}): Promise<void> {
  const { clubId, seasonId, memberId, status } = params;
  if (!FEE_STATUS_VALUES.has(status)) {
    throw new Error("Statut cotisation invalide");
  }

  const feeRef = memberFeeRef(clubId, seasonId, memberId);
  const uid = currentUid();
  await runTransaction(getAppFirestore(), async (tx) => {
    const snap = await tx.get(feeRef);
    if (!snap.exists()) {
      throw new Error("Fiche cotisation introuvable pour ce membre");
    }

    const existing = parseMemberFee(
      snap.id,
      snap.data() as Record<string, unknown>,
    );
    const payload: Record<string, unknown> = {
      [Fields.feeStatus]: status,
      [Fields.paidVia]: FeePaidVia.manual,
      [Fields.markedBy]: uid,
      [Fields.updatedAt]: serverTimestamp(),
    };

    if (status === MemberFeeStatuses.paye) {
      payload[Fields.paidAt] = serverTimestamp();
    } else {
      payload[Fields.paidAt] = deleteField();
    }

    tx.update(feeRef, payload);

    const eventType =
      status === MemberFeeStatuses.exonere
        ? FeePaymentEventTypes.exempted
        : status === MemberFeeStatuses.paye
          ? FeePaymentEventTypes.markedPaid
          : existing.status === MemberFeeStatuses.exonere
            ? FeePaymentEventTypes.unexempted
            : null;
    if (eventType) {
      appendPaymentEvent(
        tx,
        clubId,
        seasonId,
        memberId,
        paymentEventPayload({
          type: eventType,
          deltaCents: 0,
          amountPaidCentsBefore: existing.amountPaidCents,
          amountPaidCentsAfter: existing.amountPaidCents,
          statusAfter: status,
          actorUid: uid,
          paidVia: FeePaidVia.manual,
        }),
      );
    }

  });
}

/**
 * Applique en lot palier et/ou statut.
 * Crée la fiche `member_fees/{memberId}` si elle n’existe pas.
 * Sans palier, seul le statut `exonere` est autorisé (pas à payer / partiel / payé).
 * Un changement de palier (ou statut `a_payer`) recalcule le statut selon le déjà payé.
 */
export async function applyMemberFeeChanges(params: {
  clubId: string;
  seasonId: string;
  changes: MemberFeeApplyChange[];
}): Promise<void> {
  const { clubId, seasonId, changes } = params;
  if (changes.length === 0) return;

  const season = await getSeasonById(clubId, seasonId);
  if (!season) throw new Error("Saison de cotisation introuvable");

  const uid = currentUid();
  const db = getAppFirestore();
  const maxBatch = 200;
  const assignableWithoutTier = new Set<string>([MemberFeeStatuses.exonere]);

  for (let offset = 0; offset < changes.length; offset += maxBatch) {
    const slice = changes.slice(offset, offset + maxBatch);
    const batch = writeBatch(db);

    for (const change of slice) {
      if (
        change.status !== undefined &&
        !FEE_STATUS_VALUES.has(change.status)
      ) {
        throw new Error(`Statut cotisation invalide (${change.memberId})`);
      }
      if (
        change.status === MemberFeeStatuses.partiel ||
        change.status === MemberFeeStatuses.paye
      ) {
        throw new Error(
          "Les statuts Partiel et Payé s’enregistrent via un paiement (moyen + montant)",
        );
      }

      const feeRef = memberFeeRef(clubId, seasonId, change.memberId);
      const existing = change.feeExists
        ? await getMemberFee(clubId, seasonId, change.memberId)
        : null;

      const nextTierId =
        change.tierId !== undefined ? change.tierId : (existing?.tierId ?? null);
      const requestedStatus = change.status;
      const isExemptRequest = requestedStatus === MemberFeeStatuses.exonere;
      const wasExempt = existing?.status === MemberFeeStatuses.exonere;

      if (
        !nextTierId &&
        requestedStatus &&
        !assignableWithoutTier.has(requestedStatus)
      ) {
        throw new Error(
          "Sans cotisation assignée, seul le statut Exonéré est autorisé",
        );
      }

      if (!change.feeExists) {
        const createExempt = isExemptRequest;
        const createStatus = createExempt
          ? MemberFeeStatuses.exonere
          : resolveMemberFeePaymentStatus({
              isExempt: false,
              dueCents: amountDueCentsForTier({
                season,
                tierId: nextTierId,
                isExempt: false,
              }),
              amountPaidCents: 0,
              validatedAidsCents: 0,
              hasPendingAids: false,
            }).statusValue;
        if (!nextTierId && createStatus !== MemberFeeStatuses.exonere) {
          throw new Error(
            "Sans cotisation assignée, seul le statut Exonéré est autorisé",
          );
        }
        const createPayload: Record<string, unknown> = {
          [Fields.memberId]: change.memberId,
          [Fields.memberDisplayName]: change.memberDisplayName,
          [Fields.feeStatus]: createStatus,
          [Fields.amountPaidCents]: 0,
          [Fields.aids]: [],
          [Fields.markedBy]: uid,
          [Fields.createdAt]: serverTimestamp(),
          [Fields.updatedAt]: serverTimestamp(),
        };
        if (nextTierId) {
          createPayload[Fields.tierId] = nextTierId;
        }
        if (createStatus === MemberFeeStatuses.exonere) {
          createPayload[Fields.paidVia] = FeePaidVia.manual;
        }
        batch.set(feeRef, createPayload);
        if (createStatus === MemberFeeStatuses.exonere) {
          appendPaymentEvent(
            batch,
            clubId,
            seasonId,
            change.memberId,
            paymentEventPayload({
              type: FeePaymentEventTypes.exempted,
              deltaCents: 0,
              amountPaidCentsBefore: 0,
              amountPaidCentsAfter: 0,
              statusAfter: createStatus,
              actorUid: uid,
              paidVia: FeePaidVia.manual,
            }),
          );
        }
        continue;
      }

      const updatePayload: Record<string, unknown> = {
        [Fields.memberDisplayName]: change.memberDisplayName,
        [Fields.markedBy]: uid,
        [Fields.updatedAt]: serverTimestamp(),
      };

      if (change.tierId !== undefined) {
        if (change.tierId) {
          updatePayload[Fields.tierId] = change.tierId;
        } else {
          updatePayload[Fields.tierId] = deleteField();
        }
      }

      const shouldRecalc =
        change.tierId !== undefined ||
        requestedStatus === MemberFeeStatuses.aPayer ||
        isExemptRequest;

      let statusAfter = existing?.status ?? MemberFeeStatuses.aPayer;

      if (shouldRecalc) {
        const resolution = resolveMemberFeePaymentStatus({
          isExempt: isExemptRequest,
          dueCents: amountDueCentsForTier({
            season,
            tierId: nextTierId,
            isExempt: isExemptRequest,
          }),
          amountPaidCents: existing?.amountPaidCents ?? 0,
          validatedAidsCents: existing ? validatedAidsCents(existing) : 0,
          hasPendingAids:
            existing?.aids.some(
              (aid) => aid.status === FeeAidStatuses.pendingProof,
            ) ?? false,
        });
        updatePayload[Fields.feeStatus] = resolution.statusValue;
        statusAfter = resolution.statusValue;
        if (isExemptRequest) {
          updatePayload[Fields.paidVia] = FeePaidVia.manual;
          updatePayload[Fields.paidAt] = deleteField();
          if (change.tierId === undefined) {
            updatePayload[Fields.tierId] = deleteField();
          }
        } else if (resolution.isFullyPaid) {
          updatePayload[Fields.paidAt] = serverTimestamp();
        } else if (resolution.clearPaidAt) {
          updatePayload[Fields.paidAt] = deleteField();
        }
      }

      batch.set(feeRef, updatePayload, { merge: true });

      if (isExemptRequest) {
        appendPaymentEvent(
          batch,
          clubId,
          seasonId,
          change.memberId,
          paymentEventPayload({
            type: FeePaymentEventTypes.exempted,
            deltaCents: 0,
            amountPaidCentsBefore: existing?.amountPaidCents ?? 0,
            amountPaidCentsAfter: existing?.amountPaidCents ?? 0,
            statusAfter,
            actorUid: uid,
            paidVia: FeePaidVia.manual,
          }),
        );
      } else if (wasExempt && change.tierId) {
        appendPaymentEvent(
          batch,
          clubId,
          seasonId,
          change.memberId,
          paymentEventPayload({
            type: FeePaymentEventTypes.unexempted,
            deltaCents: 0,
            amountPaidCentsBefore: existing?.amountPaidCents ?? 0,
            amountPaidCentsAfter: existing?.amountPaidCents ?? 0,
            statusAfter,
            actorUid: uid,
          }),
        );
      }
    }

    await batch.commit();
  }
}
