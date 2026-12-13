import {
  FeeAidStatuses,
  Fields,
  MemberFeeStatuses,
} from "./constants";
import { toDate } from "./types";

/** Moyen de paiement accepté (aligné Flutter). */
export type FeePaymentMethod =
  | "carte_bancaire"
  | "virement"
  | "cheque"
  | "especes"
  | "ancv"
  | "cheques_vacances";

/** Palier tarifaire. */
export type FeeTier = {
  tierId: string;
  label: string;
  amountCents: number;
  /** Catégorie sport associée (optionnel, pour application intelligente). */
  category: string | null;
};

/** Saison de cotisations. */
export type FeeSeasonRecord = {
  id: string;
  seasonLabel: string;
  isActive: boolean;
  currency: string;
  paymentDeadlineAt: Date | null;
  paymentInstructions: string;
  paymentMethods: FeePaymentMethod[];
  iban: string;
  tiers: FeeTier[];
  createdBy: string;
};

/** Aide / réduction sur une fiche cotisation. */
export type FeeAidRecord = {
  id: string;
  type: string;
  label: string;
  amountCents: number;
  status: string;
  promoCode: string | null;
  validatedBy: string | null;
  validatedAt: Date | null;
};

/** Fiche cotisation membre. */
export type MemberFeeRecord = {
  id: string;
  memberDisplayName: string;
  tierId: string | null;
  status: string;
  amountPaidCents: number;
  paidAt: Date | null;
  paidVia: string | null;
  paymentProvider: string | null;
  /** Moyen hors-ligne (chèque, espèces…) si `paidVia === offline`. */
  offlineMethod: string | null;
  aids: FeeAidRecord[];
};

export const VALID_METHODS = new Set<string>([
  "carte_bancaire",
  "virement",
  "cheque",
  "especes",
  "ancv",
  "cheques_vacances",
]);

/** Entrée d’historique cotisation. */
export type FeePaymentEventRecord = {
  id: string;
  type: string;
  deltaCents: number;
  amountPaidCentsBefore: number;
  amountPaidCentsAfter: number;
  statusAfter: string;
  actorUid: string;
  createdAt: Date | null;
  offlineMethod: string | null;
  paidVia: string | null;
  paymentProvider: string | null;
  externalPaymentId: string | null;
  sessionId: string | null;
  aidId: string | null;
  aidLabel: string | null;
  aidAmountCents: number | null;
  note: string | null;
};

export function parsePaymentEvent(
  id: string,
  data: Record<string, unknown>,
): FeePaymentEventRecord {
  return {
    id,
    type: String(data[Fields.type] ?? ""),
    deltaCents: Number(data[Fields.deltaCents] ?? 0),
    amountPaidCentsBefore: Number(data[Fields.amountPaidCentsBefore] ?? 0),
    amountPaidCentsAfter: Number(data[Fields.amountPaidCentsAfter] ?? 0),
    statusAfter: String(data[Fields.statusAfter] ?? ""),
    actorUid: String(data[Fields.actorUid] ?? ""),
    createdAt: toDate(data[Fields.createdAt]),
    offlineMethod:
      data[Fields.offlineMethod] != null
        ? String(data[Fields.offlineMethod])
        : null,
    paidVia: data[Fields.paidVia] != null ? String(data[Fields.paidVia]) : null,
    paymentProvider:
      data[Fields.paymentProvider] != null
        ? String(data[Fields.paymentProvider])
        : null,
    externalPaymentId:
      data[Fields.externalPaymentId] != null
        ? String(data[Fields.externalPaymentId])
        : null,
    sessionId:
      data[Fields.sessionId] != null ? String(data[Fields.sessionId]) : null,
    aidId: data[Fields.aidId] != null ? String(data[Fields.aidId]) : null,
    aidLabel:
      data[Fields.aidLabel] != null ? String(data[Fields.aidLabel]) : null,
    aidAmountCents:
      data[Fields.aidAmountCents] != null
        ? Number(data[Fields.aidAmountCents])
        : null,
    note: data[Fields.note] != null ? String(data[Fields.note]) : null,
  };
}

function parseTiers(raw: unknown): FeeTier[] {
  if (!Array.isArray(raw)) return [];
  return raw
    .filter((item): item is Record<string, unknown> => !!item && typeof item === "object")
    .map((item) => {
      const categoryRaw = item[Fields.category];
      const category =
        typeof categoryRaw === "string" && categoryRaw.trim()
          ? categoryRaw.trim()
          : null;
      return {
        tierId: String(item[Fields.tierId] ?? ""),
        label: String(item[Fields.label] ?? ""),
        amountCents: Number(item[Fields.amountCents] ?? 0),
        category,
      };
    });
}

function parseMethods(raw: unknown): FeePaymentMethod[] {
  if (!Array.isArray(raw)) return [];
  return raw
    .map((item) => String(item))
    .filter((item): item is FeePaymentMethod => VALID_METHODS.has(item));
}

/** Parse un document fee_seasons. */
export function parseFeeSeason(
  id: string,
  data: Record<string, unknown>,
): FeeSeasonRecord {
  return {
    id,
    seasonLabel: String(data[Fields.seasonLabel] ?? ""),
    isActive: Boolean(data[Fields.isActive]),
    currency: String(data[Fields.currency] ?? "EUR"),
    paymentDeadlineAt: toDate(data[Fields.paymentDeadlineAt]),
    paymentInstructions: String(data[Fields.paymentInstructions] ?? ""),
    paymentMethods: parseMethods(data[Fields.paymentMethods]),
    iban: String(data[Fields.iban] ?? ""),
    tiers: parseTiers(data[Fields.tiers]),
    createdBy: String(data[Fields.createdBy] ?? ""),
  };
}

function parseAids(raw: unknown): FeeAidRecord[] {
  if (!Array.isArray(raw)) return [];
  return raw
    .filter((item): item is Record<string, unknown> => !!item && typeof item === "object")
    .map((item) => ({
      id: String(item[Fields.id] ?? item.id ?? ""),
      type: String(item[Fields.type] ?? "other"),
      label: String(item[Fields.label] ?? ""),
      amountCents: Number(item[Fields.amountCents] ?? 0),
      status: String(item[Fields.status] ?? FeeAidStatuses.pendingProof),
      promoCode:
        item[Fields.promoCode] != null ? String(item[Fields.promoCode]) : null,
      validatedBy:
        item[Fields.validatedBy] != null
          ? String(item[Fields.validatedBy])
          : null,
      validatedAt: toDate(item[Fields.validatedAt]),
    }));
}

/** Parse un document member_fees. */
export function parseMemberFee(
  id: string,
  data: Record<string, unknown>,
): MemberFeeRecord {
  return {
    id,
    memberDisplayName: String(data[Fields.memberDisplayName] ?? ""),
    tierId: data[Fields.tierId] != null ? String(data[Fields.tierId]) : null,
    status: String(data[Fields.feeStatus] ?? MemberFeeStatuses.aPayer),
    amountPaidCents: Number(data[Fields.amountPaidCents] ?? 0),
    paidAt: toDate(data[Fields.paidAt]),
    paidVia: data[Fields.paidVia] != null ? String(data[Fields.paidVia]) : null,
    paymentProvider:
      data[Fields.paymentProvider] != null
        ? String(data[Fields.paymentProvider])
        : null,
    offlineMethod:
      data[Fields.offlineMethod] != null
        ? String(data[Fields.offlineMethod])
        : null,
    aids: parseAids(data[Fields.aids]),
  };
}

export type SeasonWriteInput = {
  seasonLabel: string;
  currency: string;
  paymentDeadlineAt: Date | null;
  paymentInstructions: string;
  paymentMethods: FeePaymentMethod[];
  iban: string;
  tiers: FeeTier[];
  createdBy: string;
};

/** Résultat d’un encaissement groupé hors-ligne. */
export type BulkOfflinePaymentResult = {
  applied: number;
  skipped: number;
};

/** Modification cotisation / statut à appliquer (création si besoin). */
export type MemberFeeApplyChange = {
  memberId: string;
  memberDisplayName: string;
  /** `null` = retirer le palier ; `undefined` = ne pas toucher. */
  tierId?: string | null;
  /** `null` / vide interdit ; `undefined` = ne pas toucher. */
  status?: string;
  /** La fiche existait déjà avant la validation. */
  feeExists: boolean;
};

/** Résultat du recalcul de statut cotisation. */
export type MemberFeeStatusResolution = {
  statusValue: string;
  isFullyPaid: boolean;
  clearPaidAt: boolean;
};

export const FEE_STATUS_VALUES = new Set<string>([
  MemberFeeStatuses.aPayer,
  MemberFeeStatuses.partiel,
  MemberFeeStatuses.paye,
  MemberFeeStatuses.exonere,
]);
