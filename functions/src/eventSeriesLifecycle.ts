import * as admin from "firebase-admin";
import type { QueryDocumentSnapshot } from "firebase-admin/firestore";
import { HttpsError, type CallableRequest } from "firebase-functions/v2/https";
import { ClubActivityTypes, logClubActivity } from "./clubActivity";
import { requireString, requireUid } from "./common";
import { db, defineDualCallable } from "./db";
import { eventSeriesLifecycleCopy } from "./notifications/copy";
import { parisDateId } from "./notifications/deepLinks";
import { canManageEventLifecycleWith } from "./notifications/sendEventPush";
import {
  SERIES_BULK_DELETE_FIELD,
  SILENT_WRITE_FIELD,
} from "./notifications/silentWrite";
import { sendToWholeAudience } from "./notifications/triggers";
import { loadClubAccess, permissionDenied } from "./permissions";

import { planSeriesLifecycle } from "./eventSeriesLifecycleUtils";

const BATCH_LIMIT = 400;

async function commitChunks(
  docs: QueryDocumentSnapshot[],
  apply: (batch: admin.firestore.WriteBatch, doc: QueryDocumentSnapshot) => void,
): Promise<void> {
  for (let start = 0; start < docs.length; start += BATCH_LIMIT) {
    const batch = db().batch();
    for (const doc of docs.slice(start, start + BATCH_LIMIT)) apply(batch, doc);
    await batch.commit();
  }
}

/**
 * Annule ou supprime une série récurrente en une fois, avec UNE push récap à
 * l'audience (au lieu d'une par occurrence). Mêmes acteurs que l'édition
 * (`manageEvents`, ou coach `canCreateEvents` de toutes les équipes de
 * chaque occurrence). Journalise l'activité. Retourne le nombre touché.
 * Prod → v2-prod ; `applyEventSeriesLifecycleDev` → v2-dev.
 */
async function handleApplyEventSeriesLifecycle(request: CallableRequest) {
  const uid = requireUid(request);
  const data = (request.data ?? {}) as Record<string, unknown>;
  const clubId = requireString(data.clubId, "clubId");
  const seriesId = requireString(data.seriesId, "seriesId");
  const action = data.action;
  if (action !== "cancel" && action !== "delete") {
    throw new HttpsError("invalid-argument", "Action inconnue");
  }
  const title = typeof data.title === "string" ? data.title.trim() : "";

  const firestore = db();
  const access = await loadClubAccess(clubId, uid);
  const snap = await firestore
    .collection("clubs")
    .doc(clubId)
    .collection("events")
    .where("seriesId", "==", seriesId)
    .get();
  const docsById = new Map(snap.docs.map((doc) => [doc.id, doc]));
  const { targets, upcoming } = planSeriesLifecycle({
    action,
    occurrences: snap.docs.map((doc) => ({ id: doc.id, data: doc.data() })),
    todayDateId: parisDateId(new Date()),
  });
  if (targets.length === 0) return { count: 0 };
  if (!targets.every((target) => canManageEventLifecycleWith(access, target.data))) {
    throw permissionDenied(
      "Réservé aux responsables du planning ou aux coachs autorisés",
    );
  }

  const targetDocs = targets.map((target) => docsById.get(target.id)!);
  const timestamp = admin.firestore.FieldValue.serverTimestamp();
  if (action === "cancel") {
    // Écriture silencieuse : pas de push « annulé » par occurrence.
    await commitChunks(targetDocs, (batch, doc) =>
      batch.update(doc.ref, { canceled: true, [SILENT_WRITE_FIELD]: timestamp }),
    );
  } else {
    // Marque puis supprime : le trigger ignore ces suppressions marquées.
    await commitChunks(targetDocs, (batch, doc) =>
      batch.update(doc.ref, {
        [SERIES_BULK_DELETE_FIELD]: timestamp,
        [SILENT_WRITE_FIELD]: timestamp,
      }),
    );
    await commitChunks(targetDocs, (batch, doc) => batch.delete(doc.ref));
  }

  // Une push récap, ancrée sur la prochaine occurrence (son audience).
  const next = upcoming[0];
  if (next) {
    await sendToWholeAudience({
      firestore,
      clubId,
      eventId: next.id,
      eventData: next.data,
      type: action === "cancel" ? "event_canceled" : "event_deleted",
      actor: uid,
      copy: (ctx) =>
        eventSeriesLifecycleCopy(ctx, { action, upcomingCount: upcoming.length }),
    });
  }

  await logClubActivity({
    clubId,
    type:
      action === "cancel"
        ? ClubActivityTypes.eventCancelled
        : ClubActivityTypes.eventDeleted,
    actorUid: uid,
    count: targets.length,
    summary: title,
  });

  return { count: targets.length };
}

export const {
  prod: applyEventSeriesLifecycle,
  dev: applyEventSeriesLifecycleDev,
} = defineDualCallable(handleApplyEventSeriesLifecycle);
