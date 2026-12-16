import { HttpsError, type CallableRequest } from "firebase-functions/v2/https";
import { db, defineDualCallable } from "../db";
import { requireUid } from "../common";

/** Mêmes valeurs que `ProjectConfig` côté app. */
const USERS = "users";
const USAGE_DAYS = "usageDays";
const USAGE_OPT_IN_FIELD = "usageStatsOptIn";

const BATCH_LIMIT = 500;

/** Supprime tous les `users/{uid}/usageDays`, par lots de [BATCH_LIMIT]. Retourne le nombre supprimé. */
export async function deleteAllUsageDays(uid: string): Promise<number> {
  const daysRef = db().collection(USERS).doc(uid).collection(USAGE_DAYS);
  let deleted = 0;
  for (;;) {
    const snap = await daysRef.select().limit(BATCH_LIMIT).get();
    if (snap.empty) return deleted;
    const batch = db().batch();
    for (const doc of snap.docs) batch.delete(doc.ref);
    await batch.commit();
    deleted += snap.size;
  }
}

/**
 * `setUsageStatsOptIn { enabled } → {}` : écrit `users/{uid}.usageStatsOptIn`.
 * `false` : le drapeau passe d'abord à faux (l'app arrête de compter), puis
 * tous les compteurs `usageDays` du compte sont supprimés.
 */
async function handleSetUsageStatsOptIn(request: CallableRequest): Promise<Record<string, never>> {
  const uid = requireUid(request);
  const enabled = request.data?.enabled;
  if (typeof enabled !== "boolean") {
    throw new HttpsError("invalid-argument", "enabled requis");
  }
  await db().collection(USERS).doc(uid).set({ [USAGE_OPT_IN_FIELD]: enabled }, { merge: true });
  if (!enabled) await deleteAllUsageDays(uid);
  return {};
}

export const {
  prod: setUsageStatsOptIn,
  dev: setUsageStatsOptInDev,
} = defineDualCallable(handleSetUsageStatsOptIn);
