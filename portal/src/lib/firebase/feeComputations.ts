import {
  FeeAidStatuses,
  FeePaidVia,
  MemberFeeStatuses,
} from "./constants";
import {
  type MemberFeeRecord,
  type MemberFeeStatusResolution,
  type FeeSeasonRecord,
} from "./feeTypes";

const OFFLINE_METHOD_LABELS: Record<string, string> = {
  virement: "Virement",
  cheque: "Chèque",
  especes: "Espèces",
  ancv: "Chèques ANCV",
  cheques_vacances: "Chèques-vacances",
  carte_bancaire: "Carte bancaire",
};

/**
 * Libellé du moyen de paiement d’une fiche (CB Stripe, hors-ligne, etc.).
 * `null` si aucun encaissement encore enregistré.
 */
export function feePaymentMethodLabel(fee: MemberFeeRecord): string | null {
  if (fee.amountPaidCents <= 0) return null;

  const via = (fee.paidVia ?? "").toLowerCase();
  const provider = (fee.paymentProvider ?? "").toLowerCase();

  if (
    via === FeePaidVia.stripe ||
    provider.includes("stripe") ||
    provider === "carte_bancaire"
  ) {
    return "Carte (Stripe)";
  }
  if (
    via === FeePaidVia.helloasso ||
    via === FeePaidVia.inApp ||
    provider.includes("helloasso")
  ) {
    return "Carte (HelloAsso)";
  }
  if (via === FeePaidVia.offline) {
    const offline = fee.offlineMethod
      ? OFFLINE_METHOD_LABELS[fee.offlineMethod] ?? fee.offlineMethod
      : null;
    return offline ? `Hors-ligne · ${offline}` : "Hors-ligne";
  }
  if (via === FeePaidVia.manual) {
    return "Manuel";
  }
  if (fee.offlineMethod) {
    return OFFLINE_METHOD_LABELS[fee.offlineMethod] ?? fee.offlineMethod;
  }
  if (fee.amountPaidCents > 0) {
    return "Encaissé";
  }
  return null;
}

/** Début de journée calendaire (minuit local). */
export function startOfCalendarDay(date: Date): Date {
  return new Date(date.getFullYear(), date.getMonth(), date.getDate());
}

/** Vrai si deux dates tombent le même jour (local). */
export function isSameCalendarDay(a: Date, b: Date): boolean {
  return startOfCalendarDay(a).getTime() === startOfCalendarDay(b).getTime();
}

/** Vrai si aujourd'hui est le jour de l'échéance. */
export function isDeadlineToday(
  deadline: Date | null,
  clock = new Date(),
): boolean {
  if (!deadline) return false;
  return isSameCalendarDay(deadline, clock);
}

/** Vrai si l'échéance est dépassée (strictement après le jour J). */
export function isDeadlineElapsed(
  deadline: Date | null,
  clock = new Date(),
): boolean {
  if (!deadline) return false;
  const end = startOfCalendarDay(deadline);
  const today = startOfCalendarDay(clock);
  return today.getTime() > end.getTime();
}

/** Montant catalogue dû pour une fiche (palier). */
export function amountDueCents(
  fee: MemberFeeRecord,
  season: FeeSeasonRecord,
): number {
  if (fee.status === MemberFeeStatuses.exonere) return 0;
  if (!fee.tierId) return 0;
  const tier = season.tiers.find((item) => item.tierId === fee.tierId);
  return tier?.amountCents ?? 0;
}

/** Somme des aides validées. */
export function validatedAidsCents(fee: MemberFeeRecord): number {
  return fee.aids
    .filter((aid) => aid.status === FeeAidStatuses.validated)
    .reduce((sum, aid) => sum + aid.amountCents, 0);
}

/** Reste à encaisser / justifier. */
export function remainingCents(
  fee: MemberFeeRecord,
  season: FeeSeasonRecord,
): number {
  const due = amountDueCents(fee, season);
  const covered = fee.amountPaidCents + validatedAidsCents(fee);
  const remaining = due - covered;
  return remaining < 0 ? 0 : remaining;
}

/** Montant catalogue pour un palier (0 si exonéré / sans palier). */
export function amountDueCentsForTier(params: {
  season: FeeSeasonRecord;
  tierId: string | null | undefined;
  isExempt: boolean;
}): number {
  const { season, tierId, isExempt } = params;
  if (isExempt || !tierId) return 0;
  const tier = season.tiers.find((item) => item.tierId === tierId);
  return tier?.amountCents ?? 0;
}

/**
 * Recalcule le statut stocké à partir du dû, du payé et des aides.
 * Aligné sur le webhook Stripe et le client Flutter.
 */
export function resolveMemberFeePaymentStatus(params: {
  isExempt: boolean;
  dueCents: number;
  amountPaidCents: number;
  validatedAidsCents: number;
  hasPendingAids: boolean;
}): MemberFeeStatusResolution {
  const {
    isExempt,
    dueCents,
    amountPaidCents,
    validatedAidsCents: validated,
    hasPendingAids,
  } = params;

  if (isExempt) {
    return {
      statusValue: MemberFeeStatuses.exonere,
      isFullyPaid: false,
      clearPaidAt: true,
    };
  }

  const remaining = dueCents - (amountPaidCents + validated);
  if (remaining <= 0 && !hasPendingAids) {
    return {
      statusValue: MemberFeeStatuses.paye,
      isFullyPaid: true,
      clearPaidAt: false,
    };
  }

  if (amountPaidCents > 0 || validated > 0) {
    return {
      statusValue: MemberFeeStatuses.partiel,
      isFullyPaid: false,
      clearPaidAt: true,
    };
  }

  return {
    statusValue: MemberFeeStatuses.aPayer,
    isFullyPaid: false,
    clearPaidAt: true,
  };
}

/** Membre avec cotisation encore due (hors payé / exonéré). */
export function isMemberFeePaymentDue(
  fee: MemberFeeRecord,
  season: FeeSeasonRecord,
): boolean {
  if (
    fee.status === MemberFeeStatuses.paye ||
    fee.status === MemberFeeStatuses.exonere
  ) {
    return false;
  }
  return remainingCents(fee, season) > 0;
}

/** Jour J de l'échéance avec cotisation encore due. */
export function isFeeDeadlineUrgentDay(
  fee: MemberFeeRecord,
  season: FeeSeasonRecord,
  clock = new Date(),
): boolean {
  if (!isMemberFeePaymentDue(fee, season)) return false;
  return isDeadlineToday(season.paymentDeadlineAt, clock);
}
