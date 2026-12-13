import {
  deleteField,
  doc,
  getDoc,
  getDocs,
  query,
  serverTimestamp,
  Timestamp,
  updateDoc,
  where,
  writeBatch,
} from "firebase/firestore";
import { getAppFirestore } from "./app";
import { dedupeInFlight } from "./dedupeInFlight";
import { Collections, Fields } from "./constants";
import { feeSeasonsCol, feeSeasonRef } from "./feeRefs";
import {
  parseFeeSeason,
  type FeePaymentMethod,
  type FeeSeasonRecord,
  type FeeTier,
  type SeasonWriteInput,
} from "./feeTypes";

/** Charge la saison active du club (`isActive == true`). Retourne la première si plusieurs. */
export async function getActiveSeason(
  clubId: string,
): Promise<FeeSeasonRecord | null> {
  // Lue par plusieurs loaders d’une même page : une seule requête en vol.
  return dedupeInFlight(`activeSeason:${clubId}`, () =>
    queryActiveSeason(clubId),
  );
}

async function queryActiveSeason(
  clubId: string,
): Promise<FeeSeasonRecord | null> {
  const activeSeasonQuery = query(feeSeasonsCol(clubId), where(Fields.isActive, "==", true));
  const snap = await getDocs(activeSeasonQuery);
  if (snap.empty) return null;
  const first = snap.docs[0];
  return parseFeeSeason(first.id, first.data() as Record<string, unknown>);
}

function tiersPayload(tiers: FeeTier[]) {
  return tiers.map((tier) => {
    const payload: Record<string, unknown> = {
      [Fields.tierId]: tier.tierId,
      [Fields.label]: tier.label,
      [Fields.amountCents]: tier.amountCents,
    };
    if (tier.category) {
      payload[Fields.category] = tier.category;
    }
    return payload;
  });
}

/** Crée une saison active (désactive les autres si besoin). */
export async function createSeason(
  clubId: string,
  input: SeasonWriteInput,
): Promise<string> {
  const col = feeSeasonsCol(clubId);
  const newRef = doc(col);
  const data: Record<string, unknown> = {
    [Fields.seasonLabel]: input.seasonLabel,
    [Fields.isActive]: true,
    [Fields.currency]: input.currency,
    [Fields.paymentInstructions]: input.paymentInstructions,
    [Fields.paymentMethods]: input.paymentMethods,
    [Fields.tiers]: tiersPayload(input.tiers),
    [Fields.createdAt]: serverTimestamp(),
    [Fields.updatedAt]: serverTimestamp(),
    [Fields.createdBy]: input.createdBy,
  };
  if (input.paymentDeadlineAt) {
    data[Fields.paymentDeadlineAt] = Timestamp.fromDate(input.paymentDeadlineAt);
  }
  if (input.iban.trim()) {
    data[Fields.iban] = input.iban.trim();
  }

  const existingActive = await getDocs(
    query(col, where(Fields.isActive, "==", true)),
  );
  const batch = writeBatch(getAppFirestore());
  for (const activeDoc of existingActive.docs) {
    batch.update(activeDoc.ref, { [Fields.isActive]: false });
  }
  batch.set(newRef, data);
  await batch.commit();
  return newRef.id;
}

/** Met à jour uniquement les moyens de paiement d'une saison. */
export async function updateSeasonPaymentMethods(
  clubId: string,
  seasonId: string,
  paymentMethods: FeePaymentMethod[],
): Promise<void> {
  const ref = doc(
    getAppFirestore(),
    Collections.clubs,
    clubId,
    Collections.feeSeasons,
    seasonId,
  );
  await updateDoc(ref, {
    [Fields.paymentMethods]: paymentMethods,
    [Fields.updatedAt]: serverTimestamp(),
  });
}

/** Met à jour une saison existante. */
export async function updateSeason(
  clubId: string,
  seasonId: string,
  input: Omit<SeasonWriteInput, "createdBy">,
): Promise<void> {
  const ref = doc(
    getAppFirestore(),
    Collections.clubs,
    clubId,
    Collections.feeSeasons,
    seasonId,
  );
  const data: Record<string, unknown> = {
    [Fields.seasonLabel]: input.seasonLabel,
    [Fields.currency]: input.currency,
    [Fields.paymentInstructions]: input.paymentInstructions,
    [Fields.paymentMethods]: input.paymentMethods,
    [Fields.tiers]: tiersPayload(input.tiers),
    [Fields.updatedAt]: serverTimestamp(),
  };
  if (input.paymentDeadlineAt) {
    data[Fields.paymentDeadlineAt] = Timestamp.fromDate(input.paymentDeadlineAt);
  } else {
    data[Fields.paymentDeadlineAt] = deleteField();
  }
  if (input.iban.trim()) {
    data[Fields.iban] = input.iban.trim();
  } else {
    data[Fields.iban] = deleteField();
  }
  await updateDoc(ref, data);
}

/** Formate une Date en `YYYY-MM-DD` (local). */
export function formatDateInput(date: Date | null): string {
  if (!date) return "";
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, "0");
  const day = String(date.getDate()).padStart(2, "0");
  return `${year}-${month}-${day}`;
}

/** Parse `YYYY-MM-DD` en Date locale (minuit). */
export function parseDateInput(value: string): Date | null {
  const trimmed = value.trim();
  if (!trimmed) return null;
  const match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(trimmed);
  if (!match) return null;
  const year = Number(match[1]);
  const month = Number(match[2]);
  const day = Number(match[3]);
  return new Date(year, month - 1, day);
}

/** Charge une saison par id. */
export async function getSeasonById(
  clubId: string,
  seasonId: string,
): Promise<FeeSeasonRecord | null> {
  const snap = await getDoc(feeSeasonRef(clubId, seasonId));
  if (!snap.exists()) return null;
  return parseFeeSeason(snap.id, snap.data() as Record<string, unknown>);
}
