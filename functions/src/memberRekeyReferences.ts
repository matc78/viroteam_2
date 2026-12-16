/**
 * Réécriture des références d'une fiche re-keyée (équipes, compos, événements,
 * annonces, invitations, paiements, retours de séance, cotisations).
 *
 * Chaque étape interroge par l'ancien id : relancer ne refait rien.
 * Décision et invariant : voir `memberRekeyPlan.ts`.
 */
import {
  FieldPath,
  FieldValue,
  type DocumentData,
  type DocumentReference,
  type DocumentSnapshot,
  type Firestore,
  type QueryDocumentSnapshot,
} from "firebase-admin/firestore";
import { migrateTeamMemberIds } from "./eventAudienceMigrate";
import { TEAM_ROSTER_FIELDS, stringArray } from "./common";
import {
  ANNOUNCEMENT_TARGET_PEOPLE,
  buildEventRekeyPatch,
  buildLineupRekeyPatch,
  buildTeamRekeyPatch,
  feeMoveDecision,
  type FeeState,
} from "./memberRekeyPlan";
import { SILENT_WRITE_FIELD } from "./notifications/silentWrite";
import {
  TRANSACTION_CONCURRENCY,
  updateEachInTransaction,
} from "./transactions";

/**
 * Pour chaque parent de [parentRefs], lit la sous-collection [subcollection]
 * et retient les docs pour lesquels [shouldKeep] est vrai. Les `get()` sont
 * lancés par paquets de [TRANSACTION_CONCURRENCY].
 */
export async function collectSubcollectionRefs(
  parentRefs: DocumentReference[],
  subcollection: string,
  shouldKeep: (data: DocumentData) => boolean,
): Promise<DocumentReference[]> {
  const kept: DocumentReference[] = [];
  for (let start = 0; start < parentRefs.length; start += TRANSACTION_CONCURRENCY) {
    const snaps = await Promise.all(
      parentRefs
        .slice(start, start + TRANSACTION_CONCURRENCY)
        .map((parentRef) => parentRef.collection(subcollection).get()),
    );
    for (const snap of snaps) {
      for (const doc of snap.docs) {
        if (shouldKeep(doc.data())) kept.push(doc.ref);
      }
    }
  }
  return kept;
}

const EVENTS_PAGE_SIZE = 500;
const BATCH_SIZE = 400;
const EVENT_REKEY_FIELDS = [
  "teamMemberIds",
  "excludedMemberIds",
  "rsvp",
  "rsvpUpdatedAt",
  "rsvpFirstAt",
  "seenAt",
  "attendance",
];

/** Applique [updates] par lots (sous la limite de 500 écritures par batch). */
export async function commitUpdates(
  firestore: Firestore,
  updates: Array<[DocumentReference, Record<string, unknown>]>,
): Promise<void> {
  for (let start = 0; start < updates.length; start += BATCH_SIZE) {
    const batch = firestore.batch();
    for (const [ref, patch] of updates.slice(start, start + BATCH_SIZE)) {
      batch.update(ref, patch);
    }
    await batch.commit();
  }
}

/** Copie puis supprime une cotisation (copier d'abord : relançable après crash). */
export async function moveFee(params: {
  firestore: Firestore;
  sourceRef: DocumentReference;
  targetRef: DocumentReference;
  source: DocumentSnapshot;
  sourceEvents: QueryDocumentSnapshot[];
  uid: string;
}): Promise<void> {
  const { firestore, sourceRef, targetRef, source, sourceEvents, uid } = params;
  const copy = firestore.batch();
  for (const event of sourceEvents) {
    copy.set(targetRef.collection("payment_events").doc(event.id), event.data());
  }
  copy.set(targetRef, { ...source.data(), memberId: uid });
  await copy.commit();

  const cleanup = firestore.batch();
  for (const event of sourceEvents) cleanup.delete(event.ref);
  cleanup.delete(sourceRef);
  await cleanup.commit();
}
/** Compteurs de la réécriture des références. */
export type RekeyReferencesReport = {
  teams: number;
  events: number;
  announcements: number;
  invitations: number;
  paymentSessions: number;
  /** Messages perso de retour de séance (`playerMessages/{memberId}`) déplacés. */
  trainingMessages: number;
  /** Brouillons de retour dont le message perso a changé de clé. */
  trainingDrafts: number;
  /** États « retours lus » de parents dont la clé de fiche a changé. */
  trainingSeenStates: number;
  feesMoved: number;
  feesDropped: number;
  /** Saisons où deux cotisations non vides coexistent (un admin tranche). */
  feeConflictSeasonIds: string[];
  /** Compos enregistrées (`teams/{teamId}/lineups`) mises à jour. */
  lineups: number;
  /** Propositions de compo de match
   * (`events/{eventId}/matchLineups/{teamId}/coachProposals`) mises à jour. */
  matchLineups: number;
};

/**
 * Réécrit toutes les références à [from] sous [uid] : équipes, compos
 * (bibliothèque et match), événements (tous, passés compris, en écriture
 * silencieuse), annonces « Personnes », invitations, sessions de paiement,
 * retours de séance (messages perso, brouillons, états lus des parents) et
 * cotisations. Chaque étape interroge par [from] : relancer ne refait rien.
 * `rekeyPendingFrom` est effacé sauf conflit de cotisation.
 */
export async function rewriteMemberReferences(params: {
  firestore: Firestore;
  clubId: string;
  from: string;
  uid: string;
}): Promise<RekeyReferencesReport> {
  const { firestore, clubId, from, uid } = params;
  const report: RekeyReferencesReport = {
    teams: 0,
    events: 0,
    announcements: 0,
    invitations: 0,
    paymentSessions: 0,
    trainingMessages: 0,
    trainingDrafts: 0,
    trainingSeenStates: 0,
    feesMoved: 0,
    feesDropped: 0,
    feeConflictSeasonIds: [],
    lineups: 0,
    matchLineups: 0,
  };
  if (!from || !uid || from === uid) return report;

  const clubRef = firestore.collection("clubs").doc(clubId);
  const updates: Array<[DocumentReference, Record<string, unknown>]> = [];

  // Équipes, événements, annonces : patchs de tableaux / maps entiers. Ils
  // sont recalculés dans une transaction par document depuis une lecture
  // fraîche (jamais depuis le scan initial) pour ne pas écraser une écriture
  // concurrente (ex. un joueur ajouté au roster ou convoqué entre-temps).
  const teams = clubRef.collection("teams");
  const teamSnaps = await Promise.all(
    TEAM_ROSTER_FIELDS.map((field) =>
      teams.where(field, "array-contains", from).get(),
    ),
  );
  const teamDocs = new Map<string, QueryDocumentSnapshot>();
  for (const snap of teamSnaps) {
    for (const doc of snap.docs) teamDocs.set(doc.id, doc);
  }
  report.teams = await updateEachInTransaction(
    firestore,
    [...teamDocs.values()]
      .filter((doc) => buildTeamRekeyPatch(doc.data(), from, uid) != null)
      .map((doc) => doc.ref),
    (data) => buildTeamRekeyPatch(data, from, uid),
  );

  // Compos enregistrées : toutes les équipes (même si [from] n'y est plus).
  const allTeams = await teams.select().get();
  const lineupRefs = await collectSubcollectionRefs(
    allTeams.docs.map((team) => team.ref),
    "lineups",
    (data) => buildLineupRekeyPatch(data, from, uid) != null,
  );
  report.lineups = await updateEachInTransaction(
    firestore,
    lineupRefs,
    (data) => buildLineupRekeyPatch(data, from, uid),
  );

  const buildEventPatch = (data: DocumentData) => {
    const patch = buildEventRekeyPatch({
      event: data,
      from,
      to: uid,
      deleteField: FieldValue.delete(),
    });
    // Écriture technique : pas de push de convocation / modification.
    if (patch) patch[SILENT_WRITE_FIELD] = FieldValue.serverTimestamp();
    return patch;
  };
  const events = clubRef.collection("events");
  const eventRefs: DocumentReference[] = [];
  const trainingRefs: DocumentReference[] = [];
  // Parents `matchLineups/{teamId}` des propositions de coach (documents
  // fantômes : on ne peut pas les lister, on les déduit des teamIds).
  const matchLineupTeamRefs: DocumentReference[] = [];
  let lastEvent: QueryDocumentSnapshot | undefined;
  for (;;) {
    let query = events
      .orderBy(FieldPath.documentId())
      .select(...EVENT_REKEY_FIELDS, "type", "teamIds")
      .limit(EVENTS_PAGE_SIZE);
    if (lastEvent) query = query.startAfter(lastEvent);
    const page = await query.get();
    for (const doc of page.docs) {
      if (doc.get("type") === "match") {
        for (const teamId of stringArray(doc.get("teamIds"))) {
          matchLineupTeamRefs.push(doc.ref.collection("matchLineups").doc(teamId));
        }
      }
      if (!buildEventPatch(doc.data())) continue;
      eventRefs.push(doc.ref);
      if (doc.get("type") === "training") trainingRefs.push(doc.ref);
    }
    if (page.size < EVENTS_PAGE_SIZE) break;
    lastEvent = page.docs[page.docs.length - 1];
  }
  report.events = await updateEachInTransaction(firestore, eventRefs, buildEventPatch);

  // Proposition de compo de chaque coach : ids de joueurs dans les cases.
  const matchLineupRefs = await collectSubcollectionRefs(
    matchLineupTeamRefs,
    "coachProposals",
    (data) => buildLineupRekeyPatch(data, from, uid) != null,
  );
  report.matchLineups = await updateEachInTransaction(
    firestore,
    matchLineupRefs,
    (data) => buildLineupRekeyPatch(data, from, uid),
  );

  const buildAnnouncementPatch = (data: DocumentData) => {
    if (data.targetType !== ANNOUNCEMENT_TARGET_PEOPLE) return null;
    const next = migrateTeamMemberIds(stringArray(data.targetIds), from, uid);
    return next ? { targetIds: next } : null;
  };
  const announcements = await clubRef
    .collection("announcements")
    .where("targetIds", "array-contains", from)
    .get();
  report.announcements = await updateEachInTransaction(
    firestore,
    announcements.docs
      .filter((doc) => buildAnnouncementPatch(doc.data()) != null)
      .map((doc) => doc.ref),
    buildAnnouncementPatch,
  );

  const invitations = await clubRef
    .collection("invitations")
    .where("memberId", "==", from)
    .get();
  for (const doc of invitations.docs) {
    updates.push([doc.ref, { memberId: uid }]);
    report.invitations += 1;
  }

  const seasons = await clubRef.collection("fee_seasons").select().get();
  for (const season of seasons.docs) {
    const sessions = await season.ref
      .collection("payment_sessions")
      .where("memberId", "==", from)
      .get();
    for (const doc of sessions.docs) {
      updates.push([doc.ref, { memberId: uid }]);
      report.paymentSessions += 1;
    }
  }
  await commitUpdates(firestore, updates);

  // Messages perso de retour de séance : id du document = id de fiche.
  // Copier puis supprimer (relançable) ; un message déjà présent à l'uid gagne.
  const trainingMessages = await firestore
    .collectionGroup("playerMessages")
    .where("clubId", "==", clubId)
    .where("memberId", "==", from)
    .get();
  for (const source of trainingMessages.docs) {
    const targetRef = source.ref.parent.doc(uid);
    await firestore.runTransaction(async (tx) => {
      const target = await tx.get(targetRef);
      if (!target.exists) tx.set(targetRef, { ...source.data(), memberId: uid });
      tx.delete(source.ref);
    });
    report.trainingMessages += 1;
  }

  // Brouillons de retour : `playerMessages.{fiche}` (entraînements où la
  // fiche est convoquée). Un message déjà présent à l'uid gagne.
  const fromKey = new FieldPath("playerMessages", from);
  const uidKey = new FieldPath("playerMessages", uid);
  for (const trainingRef of trainingRefs) {
    const drafts = await trainingRef.collection("trainingFeedbackDrafts").get();
    for (const draft of drafts.docs) {
      const message = draft.get(fromKey);
      if (typeof message !== "string") continue;
      await draft.ref.update(
        uidKey, draft.get(uidKey) ?? message,
        fromKey, FieldValue.delete(),
      );
      report.trainingDrafts += 1;
    }
  }

  // Retours lus par les parents : `seen.{fiche}` (guardians déjà déplacés
  // sous l'uid par le cœur).
  const guardians = await clubRef
    .collection("members")
    .doc(uid)
    .collection("guardians")
    .select()
    .get();
  for (const guardian of guardians.docs) {
    const states = await firestore
      .collection("users")
      .doc(guardian.id)
      .collection("trainingFeedbackState")
      .where("clubId", "==", clubId)
      .get();
    for (const state of states.docs) {
      const seenFrom = new FieldPath("seen", from);
      const coachUids = stringArray(state.get(seenFrom));
      if (coachUids.length === 0) continue;
      await state.ref.update(
        new FieldPath("seen", uid), FieldValue.arrayUnion(...coachUids),
        seenFrom, FieldValue.delete(),
      );
      report.trainingSeenStates += 1;
    }
  }

  for (const season of seasons.docs) {
    const fees = season.ref.collection("member_fees");
    const sourceRef = fees.doc(from);
    const targetRef = fees.doc(uid);
    const [source, target] = await firestore.getAll(sourceRef, targetRef);
    if (!source.exists) continue;
    const [sourceEvents, targetEvents] = await Promise.all([
      sourceRef.collection("payment_events").get(),
      targetRef.collection("payment_events").limit(1).get(),
    ]);
    const sourceState: FeeState = {
      data: source.data()!,
      paymentEventCount: sourceEvents.size,
    };
    const targetState: FeeState = target.exists
      ? { data: target.data()!, paymentEventCount: targetEvents.size }
      : null;
    const decision = feeMoveDecision(sourceState, targetState);
    if (decision === "conflict") {
      report.feeConflictSeasonIds.push(season.id);
    } else if (decision === "drop-empty-source") {
      await sourceRef.delete();
      report.feesDropped += 1;
    } else if (decision === "move" || decision === "drop-empty-target-then-move") {
      await moveFee({
        firestore,
        sourceRef,
        targetRef,
        source,
        sourceEvents: sourceEvents.docs,
        uid,
      });
      report.feesMoved += 1;
    }
  }

  const memberRef = clubRef.collection("members").doc(uid);
  const member = await memberRef.get();
  if (member.exists && member.get("rekeyPendingFrom") === from) {
    if (report.feeConflictSeasonIds.length === 0) {
      await memberRef.update({
        rekeyPendingFrom: FieldValue.delete(),
        [REKEY_FAILED_AT_FIELD]: FieldValue.delete(),
        [REKEY_FAILURE_COUNT_FIELD]: FieldValue.delete(),
        [REKEY_LAST_ERROR_FIELD]: FieldValue.delete(),
        [REKEY_FEE_CONFLICT_FIELD]: FieldValue.delete(),
      });
    } else {
      // Conflit de cotisation : un admin tranche ; la reprise automatique
      // (`memberRekeyResume.ts`) ignore cette fiche.
      await memberRef.update({
        [REKEY_FEE_CONFLICT_FIELD]: report.feeConflictSeasonIds,
      });
    }
  }
  return report;
}

/** Re-keying de références en échec : horodatage du dernier échec. */
export const REKEY_FAILED_AT_FIELD = "rekeyFailedAt";
/** Nombre d'échecs consécutifs de la réécriture des références. */
export const REKEY_FAILURE_COUNT_FIELD = "rekeyFailureCount";
/** Message (tronqué) du dernier échec. */
export const REKEY_LAST_ERROR_FIELD = "rekeyLastError";
/** Saisons en conflit de cotisation (reprise automatique suspendue). */
export const REKEY_FEE_CONFLICT_FIELD = "rekeyFeeConflictSeasonIds";
