import { randomUUID } from "node:crypto";
import { FieldValue, Timestamp } from "firebase-admin/firestore";
import { HttpsError, type CallableRequest } from "firebase-functions/v2/https";
import { db, defineDualCallable } from "../db";
import { requireString, requireUid } from "../common";
import { parseLockerPerson } from "./lockerParse";
import { seasonKeyOf } from "./lockerSeason";
import {
  CLICKER_REFUSAL,
  clickerRank,
  clickerRankTeamIndex,
  nextRecord,
  parisIsoWeekKey,
  parseClickerState,
  seasonEntries,
  startRefusal,
  submitRefusal,
  validateClickerScore,
  type ClickerRefusal,
  type ClickerTeamEntry,
} from "./lockerClicker";

/** Mêmes valeurs que `ProjectConfig` côté app. */
const CLUBS = "clubs";
const MEMBERS = "members";
const TEAMS = "teams";
const LOCKER_STATS = "lockerStats";
const LOCKER_CLICKER = "lockerClicker";
const LOCKER_CLICKER_RECORDS_COLLECTION = "clicker";
const LOCKER_CLICKER_RECORDS_DOC = "records";
const PLAYER_IDS_FIELD = "playerIds";

const REFUSAL_MESSAGES: Record<ClickerRefusal, string> = {
  not_a_player: "Le doigt d'or est réservé aux joueurs d'une équipe du club",
  already_played: "Tu as déjà joué cette semaine — prochaine partie lundi",
  unknown_game: "Cette partie n'est plus valable",
  already_submitted: "Cette partie a déjà été enregistrée",
};

function refuse(reason: ClickerRefusal): never {
  const code = reason === CLICKER_REFUSAL.notAPlayer ? "permission-denied" : "failed-precondition";
  throw new HttpsError(code, REFUSAL_MESSAGES[reason], { reason });
}

/**
 * Équipes du club où le compte joue (`playerIds`, sparrings compris), dans
 * l'ordre des équipes du club (id de document, comme le calcul de nuit).
 * Refuse (`permission-denied`) si la fiche `members/{uid}` est absente ou s'il
 * ne joue nulle part.
 */
async function requirePlayer(
  clubRef: FirebaseFirestore.DocumentReference,
  uid: string
): Promise<{ teamIds: string[]; member: FirebaseFirestore.DocumentData }> {
  const [memberSnap, teamsSnap] = await Promise.all([
    clubRef.collection(MEMBERS).doc(uid).get(),
    clubRef.collection(TEAMS).where(PLAYER_IDS_FIELD, "array-contains", uid).get(),
  ]);
  const teamIds = teamsSnap.docs.map((doc) => doc.id).sort();
  if (!memberSnap.exists || teamIds.length === 0) refuse(CLICKER_REFUSAL.notAPlayer);
  return { teamIds, member: memberSnap.data() ?? {} };
}

/**
 * `startLockerClicker { clubId } → { gameId }` : consomme la partie de la
 * semaine ISO (lundi 0 h Paris) et renvoie son identifiant. Refus si le compte
 * ne joue dans aucune équipe du club ou a déjà lancé une partie cette semaine.
 */
async function handleStartLockerClicker(request: CallableRequest): Promise<{ gameId: string }> {
  const uid = requireUid(request);
  const clubId = requireString(request.data?.clubId, "clubId");
  const clubRef = db().collection(CLUBS).doc(clubId);
  await requirePlayer(clubRef, uid);
  const stateRef = clubRef.collection(LOCKER_CLICKER).doc(uid);
  const weekKey = parisIsoWeekKey(new Date());
  const gameId = randomUUID();
  await db().runTransaction(async (tx) => {
    const state = parseClickerState((await tx.get(stateRef)).data());
    const refusal = startRefusal(state, weekKey);
    if (refusal) refuse(refusal);
    tx.set(stateRef, { lastWeek: weekKey, gameId, gameSubmitted: false }, { merge: true });
  });
  return { gameId };
}

type SubmitResponse = { accepted: boolean; best: number; rank: number | null };

/**
 * `submitLockerClicker { clubId, gameId, taps, durationMs, teamId? } → { accepted, best, rank }` :
 * enregistre le score de la partie lancée. Score hors bornes → `accepted:
 * false` (la semaine reste consommée). En transaction : record perso mis à
 * jour s'il progresse (ou nouvelle saison), puis records de chaque équipe où
 * il joue. `rank` = rang dans l'équipe `teamId` (feuille ouverte) s'il y joue,
 * sinon dans sa première équipe ; `null` sans record.
 */
async function handleSubmitLockerClicker(request: CallableRequest): Promise<SubmitResponse> {
  const uid = requireUid(request);
  const clubId = requireString(request.data?.clubId, "clubId");
  const gameId = requireString(request.data?.gameId, "gameId");
  const taps = request.data?.taps;
  const durationMs = request.data?.durationMs;
  const accepted = validateClickerScore({ taps, durationMs });

  const clubRef = db().collection(CLUBS).doc(clubId);
  const [{ teamIds, member }, clubSnap] = await Promise.all([requirePlayer(clubRef, uid), clubRef.get()]);
  const seasonEnd = clubSnap.get("seasonEndDate");
  const seasonKey = seasonKeyOf(seasonEnd instanceof Timestamp ? seasonEnd.toDate() : null);
  const person = parseLockerPerson(member);
  const stateRef = clubRef.collection(LOCKER_CLICKER).doc(uid);
  const recordRefs = teamIds.map((teamId) =>
    clubRef
      .collection(LOCKER_STATS)
      .doc(teamId)
      .collection(LOCKER_CLICKER_RECORDS_COLLECTION)
      .doc(LOCKER_CLICKER_RECORDS_DOC)
  );
  const rankIndex = clickerRankTeamIndex(teamIds, request.data?.teamId);
  const now = new Date();

  return db().runTransaction(async (tx) => {
    const [stateSnap, ...recordSnaps] = await tx.getAll(stateRef, ...recordRefs);
    const state = parseClickerState(stateSnap.data());
    const refusal = submitRefusal(state, gameId);
    if (refusal) refuse(refusal);

    const record = nextRecord(state, accepted ? { taps: taps as number, at: now } : null, seasonKey);
    tx.set(
      stateRef,
      {
        gameSubmitted: true,
        plays: FieldValue.increment(1),
        ...(record.improved ? { best: record.best, bestAt: now, seasonKey } : {}),
      },
      { merge: true }
    );

    const teamEntries = recordSnaps.map((snap) => seasonEntries(snap.data(), seasonKey));
    if (record.improved) {
      const entry: ClickerTeamEntry = { best: record.best, at: now, ...person };
      recordRefs.forEach((ref, index) => {
        tx.set(ref, { seasonKey, entries: { ...teamEntries[index], [uid]: entry } });
      });
    }

    const bests = Object.fromEntries(
      Object.entries(teamEntries[rankIndex]).map(([id, value]) => [id, value.best as number])
    );
    return { accepted, best: record.best, rank: clickerRank(bests, uid, record.best) };
  });
}

export const {
  prod: startLockerClicker,
  dev: startLockerClickerDev,
} = defineDualCallable(handleStartLockerClicker);

export const {
  prod: submitLockerClicker,
  dev: submitLockerClickerDev,
} = defineDualCallable(handleSubmitLockerClicker);
