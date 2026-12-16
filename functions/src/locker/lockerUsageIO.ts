import { FieldPath } from "firebase-admin/firestore";
import { db } from "../db";
import { parisDayId } from "./lockerSeason";
import { LOCKER_WINDOW_DAYS, type UsageDay } from "./lockerTypes";

/** Mêmes valeurs que `ProjectConfig` côté app. */
const USERS = "users";
const USAGE_DAYS = "usageDays";
const USAGE_OPT_IN_FIELD = "usageStatsOptIn";

const DAY_MS = 24 * 60 * 60 * 1000;
/** Comptes lus par appel `getAll`. */
const GET_ALL_CHUNK = 100;
/** Comptes dont on lit / purge les `usageDays` en parallèle. */
const ACCOUNT_CONCURRENCY = 20;
/** Les jours plus vieux que ça sont supprimés (on n'en lit que 30). */
const USAGE_RETENTION_DAYS = 60;
/** Suppressions au plus par compte et par nuit (rattrapage étalé sinon). */
const PURGE_LIMIT_PER_ACCOUNT = 100;
const BATCH_LIMIT = 500;

/** Applique `run` à `items` par lots de `size` en parallèle (lots successifs). */
async function inChunks<T, R>(items: T[], size: number, run: (item: T) => Promise<R>): Promise<R[]> {
  const results: R[] = [];
  for (let i = 0; i < items.length; i += size) {
    results.push(...(await Promise.all(items.slice(i, i + size).map(run))));
  }
  return results;
}

function count(value: unknown): number {
  return typeof value === "number" && Number.isFinite(value) ? value : 0;
}

/** Comptes de `uids` ayant activé les stats d'usage (`usageStatsOptIn == true`). */
export async function loadOptedUids(uids: string[]): Promise<Set<string>> {
  const unique = [...new Set(uids)];
  const opted = new Set<string>();
  for (let i = 0; i < unique.length; i += GET_ALL_CHUNK) {
    const refs = unique.slice(i, i + GET_ALL_CHUNK).map((uid) => db().collection(USERS).doc(uid));
    if (refs.length === 0) continue;
    const snaps = await db().getAll(...refs, { fieldMask: [USAGE_OPT_IN_FIELD] });
    for (const snap of snaps) {
      if (snap.exists && snap.get(USAGE_OPT_IN_FIELD) === true) opted.add(snap.id);
    }
  }
  return opted;
}

/**
 * Jours d'usage des 30 derniers jours (aujourd'hui compris, jour Europe/Paris)
 * par compte : une requête bornée par compte, [ACCOUNT_CONCURRENCY] à la fois.
 */
export async function loadUsageDays(uids: string[], now: Date): Promise<Record<string, UsageDay[]>> {
  const from = parisDayId(new Date(now.getTime() - (LOCKER_WINDOW_DAYS - 1) * DAY_MS));
  const to = parisDayId(now);
  const unique = [...new Set(uids)];
  const perAccount = await inChunks(unique, ACCOUNT_CONCURRENCY, async (uid) => {
    const snap = await db()
      .collection(USERS)
      .doc(uid)
      .collection(USAGE_DAYS)
      .where(FieldPath.documentId(), ">=", from)
      .where(FieldPath.documentId(), "<=", to)
      .limit(LOCKER_WINDOW_DAYS + 1)
      .get();
    return snap.docs.map((doc) => ({ seconds: count(doc.get("seconds")), opens: count(doc.get("opens")) }));
  });
  return Object.fromEntries(unique.map((uid, index) => [uid, perAccount[index]]));
}

/**
 * Supprime les `usageDays` de plus de 60 jours des comptes donnés
 * (au plus [PURGE_LIMIT_PER_ACCOUNT] par compte). Retourne le nombre supprimé.
 */
export async function purgeOldUsageDays(uids: string[], now: Date): Promise<number> {
  const cutoff = parisDayId(new Date(now.getTime() - USAGE_RETENTION_DAYS * DAY_MS));
  const refsPerAccount = await inChunks([...new Set(uids)], ACCOUNT_CONCURRENCY, async (uid) => {
    const snap = await db()
      .collection(USERS)
      .doc(uid)
      .collection(USAGE_DAYS)
      .where(FieldPath.documentId(), "<", cutoff)
      .select()
      .limit(PURGE_LIMIT_PER_ACCOUNT)
      .get();
    return snap.docs.map((doc) => doc.ref);
  });
  const refs = refsPerAccount.flat();
  for (let i = 0; i < refs.length; i += BATCH_LIMIT) {
    const batch = db().batch();
    for (const ref of refs.slice(i, i + BATCH_LIMIT)) batch.delete(ref);
    await batch.commit();
  }
  return refs.length;
}
