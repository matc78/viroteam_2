import type { FeeTrackingRow } from "@/lib/dashboard/feesTracking";
import {
  FeeAidStatuses,
  MemberFeeStatuses,
} from "@/lib/firebase/constants";
import type { FeeTier } from "@/lib/firebase/feeService";
import type { StatusTone } from "@/components/ui/StatusBadge";
import { formatEuros } from "./feesFormat";

/** Vue liste : à traiter, tous, payés, partiels, reste dû. */
export type FeesStatusView = "pending" | "all" | "paid" | "partial" | "due";

/** Statuts possibles d'une action sur une aide (valider / refuser). */
export type FeeAidActionStatus =
  | typeof FeeAidStatuses.validated
  | typeof FeeAidStatuses.rejected;

export function feeStatusTone(status: string | null): StatusTone {
  if (status === MemberFeeStatuses.paye) return "success";
  if (status === MemberFeeStatuses.partiel) return "warning";
  if (status === MemberFeeStatuses.aPayer) return "danger";
  return "neutral";
}

export function tierOptionLabel(tier: FeeTier): string {
  return `${tier.label} — ${formatEuros(tier.amountCents)}`;
}

export function matchesStatusView(
  row: FeeTrackingRow,
  view: FeesStatusView,
): boolean {
  switch (view) {
    case "pending":
      return row.needsAction;
    case "paid":
      return (
        row.status === MemberFeeStatuses.paye ||
        row.status === MemberFeeStatuses.exonere
      );
    case "partial":
      return row.status === MemberFeeStatuses.partiel;
    case "due":
      return row.remainingCents > 0;
    case "all":
      return true;
  }
}

export function statusViewMetaLabel(view: FeesStatusView): string {
  switch (view) {
    case "pending":
      return "actions en attente";
    case "paid":
      return "payés / exonérés";
    case "partial":
      return "paiement partiel";
    case "due":
      return "avec reste dû";
    case "all":
      return "tous les membres";
  }
}

export function statusViewEmptyLabel(view: FeesStatusView): string {
  switch (view) {
    case "pending":
      return "Rien à traiter — tout est à jour. Consulte Payés pour le détail.";
    case "paid":
      return "Aucun membre payé ou exonéré pour l’instant.";
    case "partial":
      return "Aucun paiement partiel.";
    case "due":
      return "Aucun reste dû.";
    case "all":
      return "Aucun membre ne correspond aux filtres.";
  }
}
