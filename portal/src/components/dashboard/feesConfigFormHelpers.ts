import type { FeeCurrency, FeePaymentMethod, FeeTierDraft } from "@/lib/dashboard/feesConfig";
import type { StripeConnectStatus } from "@/lib/firebase/clubService";
import type { StatusTone } from "@/components/ui/StatusBadge";

/** Explication du montant CB affiché à côté du montant club. */
export const CARD_FEE_INFO =
  "Le montant CB couvre les frais Stripe (1,5 % + 0,25 €) et 1 € pour la plateforme, pour que le club reçoive le montant saisi.";

/** Instantané comparable pour détecter les changements non enregistrés. */
export type FeesFormSnapshot = {
  seasonLabel: string;
  currency: FeeCurrency;
  paymentDeadline: string;
  seasonEndDate: string;
  paymentInstructions: string;
  iban: string;
  paymentMethods: FeePaymentMethod[];
  tiers: FeeTierDraft[];
  onlinePaymentEnabled: boolean;
};

/** Instantané comparable pour détecter les changements non enregistrés. */
export function buildFormSnapshot(params: {
  seasonLabel: string;
  currency: FeeCurrency;
  paymentDeadline: string;
  seasonEndDate: string;
  paymentInstructions: string;
  iban: string;
  paymentMethods: FeePaymentMethod[];
  tiers: FeeTierDraft[];
  onlinePaymentEnabled: boolean;
}): FeesFormSnapshot {
  return {
    seasonLabel: params.seasonLabel,
    currency: params.currency,
    paymentDeadline: params.paymentDeadline,
    seasonEndDate: params.seasonEndDate,
    paymentInstructions: params.paymentInstructions,
    iban: params.iban,
    paymentMethods: [...params.paymentMethods].sort(),
    tiers: params.tiers.map((tier) => ({
      id: tier.id,
      label: tier.label,
      amountCents: tier.amountCents,
      category: tier.category,
    })),
    onlinePaymentEnabled: params.onlinePaymentEnabled,
  };
}

/** Compare deux instantanés de formulaire cotisations. */
export function snapshotsEqual(a: FeesFormSnapshot, b: FeesFormSnapshot): boolean {
  return JSON.stringify(a) === JSON.stringify(b);
}

/** Ton du badge de statut Stripe Connect. */
export function stripeStatusTone(status: StripeConnectStatus): StatusTone {
  switch (status) {
    case "complete":
      return "success";
    case "pending":
      return "warning";
    case "restricted":
      return "danger";
    default:
      return "neutral";
  }
}

/** Libellé du statut Connect Stripe. */
export function stripeStatusLabel(status: StripeConnectStatus): string {
  switch (status) {
    case "complete":
      return "Prêt";
    case "pending":
      return "En cours";
    case "restricted":
      return "Restreint";
    default:
      return "Non connecté";
  }
}

/** Formate une date locale en `YYYY-MM-DD`. */
export function toDateInputValue(date: Date): string {
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, "0");
  const day = String(date.getDate()).padStart(2, "0");
  return `${year}-${month}-${day}`;
}
