"use client";

import { useEffect, useState } from "react";
import { useToast } from "@/components/ToastProvider";
import type {
  FeeTrackingRow,
  FeesTrackingData,
} from "@/lib/dashboard/feesTracking";
import {
  MemberFeeStatuses,
  type OfflinePaymentMethod,
} from "@/lib/firebase/constants";
import {
  adjustMemberFeePaidAmount,
  applyMemberFeeChanges,
  validateOfflinePayment,
} from "@/lib/firebase/feeService";
import { formatEuros } from "./feesFormat";

/** Moyen hors-ligne par défaut (pas de choix à chaque encaissement). */
export const DEFAULT_OFFLINE_METHOD: OfflinePaymentMethod = "especes";

type UseFeeTrackingCorrectParams = {
  clubId: string;
  /** Données de suivi (null tant que chargées / sans saison). */
  data: FeesTrackingData | null;
  reload: () => void;
};

/**
 * État et actions de la modale « Corriger » : changement de tarif,
 * ajustement du montant payé, enregistrement du reste dû, exonération.
 * Garde la modale alignée sur les données temps réel.
 */
export function useFeeTrackingCorrect({
  clubId,
  data,
  reload,
}: UseFeeTrackingCorrectParams) {
  const { showToast } = useToast();
  const [correctRow, setCorrectRow] = useState<FeeTrackingRow | null>(null);
  const [correctError, setCorrectError] = useState<string | null>(null);
  const [correctBusy, setCorrectBusy] = useState(false);

  /** Garde la modale alignée sur les données temps réel. */
  useEffect(() => {
    if (!correctRow || !data) return;
    const fresh = data.rows.find((row) => row.memberId === correctRow.memberId);
    if (!fresh) {
      setCorrectRow(null);
      return;
    }
    if (
      fresh.status !== correctRow.status ||
      fresh.tierId !== correctRow.tierId ||
      fresh.amountPaidCents !== correctRow.amountPaidCents ||
      fresh.remainingCents !== correctRow.remainingCents ||
      fresh.amountDueCents !== correctRow.amountDueCents ||
      fresh.paymentMethodLabel !== correctRow.paymentMethodLabel
    ) {
      setCorrectRow(fresh);
    }
  }, [data, correctRow]);

  function openCorrect(row: FeeTrackingRow) {
    setCorrectError(null);
    setCorrectRow(row);
  }

  function closeCorrect() {
    if (correctBusy) return;
    setCorrectRow(null);
    setCorrectError(null);
  }

  async function correctChangeTier(tierId: string) {
    if (!data || !correctRow) return;
    const wasExonere = correctRow.status === MemberFeeStatuses.exonere;
    setCorrectBusy(true);
    setCorrectError(null);
    try {
      await applyMemberFeeChanges({
        clubId,
        seasonId: data.season.id,
        changes: [
          {
            memberId: correctRow.memberId,
            memberDisplayName: correctRow.displayName,
            tierId,
            status: MemberFeeStatuses.aPayer,
            feeExists: Boolean(correctRow.fee),
          },
        ],
      });
      const paidHint =
        correctRow.amountPaidCents > 0
          ? ` — statut recalculé (${formatEuros(correctRow.amountPaidCents)} déjà payé)`
          : "";
      setCorrectRow(null);
      showToast(
        wasExonere
          ? "Membre désexonéré — tarif assigné"
          : `Tarif mis à jour${paidHint}`,
        "success",
      );
      await reload();
    } catch (err) {
      setCorrectError(
        err instanceof Error ? err.message : "Échec du changement de tarif",
      );
    } finally {
      setCorrectBusy(false);
    }
  }

  async function correctAdjustPaid(values: {
    amountPaidCents: number;
    note: string | null;
  }) {
    if (!data || !correctRow) return;
    setCorrectBusy(true);
    setCorrectError(null);
    try {
      await adjustMemberFeePaidAmount({
        clubId,
        seasonId: data.season.id,
        memberId: correctRow.memberId,
        amountPaidCents: values.amountPaidCents,
        season: data.season,
        note: values.note,
      });
      setCorrectRow(null);
      showToast("Montant déjà payé mis à jour", "success");
      await reload();
    } catch (err) {
      setCorrectError(
        err instanceof Error ? err.message : "Échec de la correction",
      );
    } finally {
      setCorrectBusy(false);
    }
  }

  async function correctMarkPaid() {
    if (!data || !correctRow || correctRow.remainingCents <= 0) return;
    setCorrectBusy(true);
    setCorrectError(null);
    try {
      await validateOfflinePayment({
        clubId,
        seasonId: data.season.id,
        memberId: correctRow.memberId,
        offlineMethod: DEFAULT_OFFLINE_METHOD,
        amountCents: correctRow.remainingCents,
        season: data.season,
      });
      setCorrectRow(null);
      showToast(
        `Reste dû enregistré (${formatEuros(correctRow.remainingCents)})`,
        "success",
      );
      await reload();
    } catch (err) {
      setCorrectError(
        err instanceof Error ? err.message : "Échec du paiement",
      );
    } finally {
      setCorrectBusy(false);
    }
  }

  async function correctExonerate() {
    if (!data || !correctRow) return;
    setCorrectBusy(true);
    setCorrectError(null);
    try {
      await applyMemberFeeChanges({
        clubId,
        seasonId: data.season.id,
        changes: [
          {
            memberId: correctRow.memberId,
            memberDisplayName: correctRow.displayName,
            tierId: null,
            status: MemberFeeStatuses.exonere,
            feeExists: Boolean(correctRow.fee),
          },
        ],
      });
      setCorrectRow(null);
      showToast("Membre exonéré", "success");
      await reload();
    } catch (err) {
      setCorrectError(
        err instanceof Error ? err.message : "Échec de l’exonération",
      );
    } finally {
      setCorrectBusy(false);
    }
  }

  return {
    correctRow,
    correctBusy,
    correctError,
    openCorrect,
    closeCorrect,
    correctChangeTier,
    correctAdjustPaid,
    correctMarkPaid,
    correctExonerate,
  };
}
