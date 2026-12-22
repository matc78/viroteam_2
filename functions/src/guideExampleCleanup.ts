import { onSchedule } from "firebase-functions/v2/scheduler";
import { db, runWithDatabase, type FirestoreDatabaseId } from "./db";
import { GUIDE_EXAMPLE_FIELD, isStaleGuideExample } from "./guideExample";
import { isClubEventDoc } from "./notifications/clubEvents";

const REGION = "europe-west1";

/**
 * Supprime les événements d'exemple du guide oubliés (plus de 24 h) : filet
 * de sécurité si l'app n'a pas pu les supprimer à la sortie du guide. Le
 * trigger de push ignore ces suppressions (`isGuideExampleEvent`).
 */
async function purgeStaleGuideExamples(now: Date): Promise<void> {
  const snap = await db()
    .collectionGroup("events")
    .where(GUIDE_EXAMPLE_FIELD, "==", true)
    .get();
  const stale = snap.docs.filter(
    (doc) => isClubEventDoc(doc) && isStaleGuideExample(doc.data(), now.getTime())
  );
  if (stale.length === 0) return;
  const writer = db().bulkWriter();
  for (const doc of stale) void writer.delete(doc.ref);
  await writer.close();
  console.log("cleanupGuideExamples", { deleted: stale.length });
}

function defineCleanupGuideExamplesSchedule(databaseId: FirestoreDatabaseId) {
  return onSchedule(
    {
      // Chaque nuit à 4h15 (Paris).
      schedule: "15 4 * * *",
      timeZone: "Europe/Paris",
      region: REGION,
      timeoutSeconds: 300,
    },
    async () => {
      await runWithDatabase(databaseId, () => purgeStaleGuideExamples(new Date()));
    }
  );
}

export const cleanupGuideExamples = defineCleanupGuideExamplesSchedule("v2-prod");
export const cleanupGuideExamplesDev = defineCleanupGuideExamplesSchedule("v2-dev");
