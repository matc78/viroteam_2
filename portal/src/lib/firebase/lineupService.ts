import {
  addDoc,
  collection,
  deleteDoc,
  doc,
  getDocs,
  limit,
  onSnapshot,
  orderBy,
  query,
  serverTimestamp,
  setDoc,
  type Unsubscribe,
  updateDoc,
  where,
} from "firebase/firestore";
import { getAppFirestore } from "@/lib/firebase/app";
import { Collections, Fields } from "@/lib/firebase/constants";
import { lineupNameKey } from "@/lib/lineup/lineupLogic";
import {
  lineupSlotsToFirestore,
  parseMatchLineup,
  parseSavedLineup,
  type LineupSlots,
  type MatchLineup,
  type SavedLineup,
} from "@/lib/lineup/lineupTypes";

/** `clubs/{clubId}/teams/{teamId}/lineups` : bibliothèque de compos de l'équipe. */
function savedCol(clubId: string, teamId: string) {
  return collection(
    getAppFirestore(),
    Collections.clubs,
    clubId,
    Collections.teams,
    teamId,
    Collections.lineups,
  );
}

/** `clubs/{clubId}/events/{eventId}/matchLineups/{teamId}/coachProposals`. */
function proposalsCol(clubId: string, eventId: string, teamId: string) {
  return collection(
    getAppFirestore(),
    Collections.clubs,
    clubId,
    Collections.events,
    eventId,
    Collections.matchLineups,
    teamId,
    Collections.coachProposals,
  );
}

/** Écoute les compos enregistrées de l'équipe, plus récentes d'abord. */
export function watchSavedLineups(
  params: { clubId: string; teamId: string },
  onNext: (lineups: SavedLineup[]) => void,
  onError: (error: Error) => void,
): Unsubscribe {
  return onSnapshot(
    query(
      savedCol(params.clubId, params.teamId),
      orderBy(Fields.updatedAt, "desc"),
    ),
    (snap) =>
      onNext(
        snap.docs.map((docSnap) =>
          parseSavedLineup(docSnap.id, docSnap.data() as Record<string, unknown>),
        ),
      ),
    (error) => onError(error),
  );
}

/** Première compo de l'équipe dont le `nameKey` vaut [nameKey], ou `null`. */
export async function findSavedLineupByNameKey(params: {
  clubId: string;
  teamId: string;
  nameKey: string;
}): Promise<SavedLineup | null> {
  const snap = await getDocs(
    query(
      savedCol(params.clubId, params.teamId),
      where(Fields.nameKey, "==", params.nameKey),
      limit(1),
    ),
  );
  if (snap.empty) return null;
  const first = snap.docs[0];
  return parseSavedLineup(first.id, first.data() as Record<string, unknown>);
}

/**
 * Enregistre [slots] sous [name] : met à jour la compo de même `nameKey`
 * si elle existe, sinon en crée une.
 */
export async function saveNamedLineup(params: {
  clubId: string;
  teamId: string;
  uid: string;
  name: string;
  slots: LineupSlots;
}): Promise<"created" | "updated"> {
  const name = params.name.trim();
  const nameKey = lineupNameKey(params.name);
  const existing = await findSavedLineupByNameKey({
    clubId: params.clubId,
    teamId: params.teamId,
    nameKey,
  });
  const slotFields = lineupSlotsToFirestore(params.slots);
  const col = savedCol(params.clubId, params.teamId);

  if (existing) {
    await updateDoc(doc(col, existing.id), {
      [Fields.name]: name,
      ...slotFields,
      [Fields.updatedBy]: params.uid,
      [Fields.updatedAt]: serverTimestamp(),
    });
    return "updated";
  }

  await addDoc(col, {
    [Fields.name]: name,
    [Fields.nameKey]: nameKey,
    ...slotFields,
    [Fields.createdBy]: params.uid,
    [Fields.updatedBy]: params.uid,
    [Fields.createdAt]: serverTimestamp(),
    [Fields.updatedAt]: serverTimestamp(),
  });
  return "created";
}

/** Supprime la compo enregistrée [lineupId] de l'équipe. */
export async function deleteSavedLineup(params: {
  clubId: string;
  teamId: string;
  lineupId: string;
}): Promise<void> {
  await deleteDoc(doc(savedCol(params.clubId, params.teamId), params.lineupId));
}

/** Écoute les propositions des coachs de [teamId] pour le match. */
export function watchMatchLineupProposals(
  params: { clubId: string; eventId: string; teamId: string },
  onNext: (proposals: MatchLineup[]) => void,
  onError: (error: Error) => void,
): Unsubscribe {
  return onSnapshot(
    proposalsCol(params.clubId, params.eventId, params.teamId),
    (snap) =>
      onNext(
        snap.docs.map((docSnap) =>
          parseMatchLineup(docSnap.id, docSnap.data() as Record<string, unknown>),
        ),
      ),
    (error) => onError(error),
  );
}

/**
 * Écrit la proposition du coach [uid] (remplacement complet, sans merge) :
 * cases vidées et sources absentes disparaissent du document.
 */
export async function submitMatchLineupProposal(params: {
  clubId: string;
  eventId: string;
  teamId: string;
  uid: string;
  slots: LineupSlots;
  sourceLineupId: string | null;
  sourceLineupName: string | null;
}): Promise<void> {
  await setDoc(
    doc(
      proposalsCol(params.clubId, params.eventId, params.teamId),
      params.uid,
    ),
    {
      ...lineupSlotsToFirestore(params.slots),
      [Fields.updatedBy]: params.uid,
      [Fields.updatedAt]: serverTimestamp(),
      [Fields.sourceLineupId]: params.sourceLineupId,
      [Fields.sourceLineupName]: params.sourceLineupName,
    },
  );
}
