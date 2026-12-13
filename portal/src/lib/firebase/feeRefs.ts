import {
  collection,
  doc,
} from "firebase/firestore";
import { getAppFirestore, getFirebaseAuth } from "./app";
import { Collections } from "./constants";

export function feeSeasonsCol(clubId: string) {
  return collection(
    getAppFirestore(),
    Collections.clubs,
    clubId,
    Collections.feeSeasons,
  );
}

export function memberFeesCol(clubId: string, seasonId: string) {
  return collection(
    getAppFirestore(),
    Collections.clubs,
    clubId,
    Collections.feeSeasons,
    seasonId,
    Collections.memberFees,
  );
}

export function paymentEventsCol(
  clubId: string,
  seasonId: string,
  memberId: string,
) {
  return collection(
    getAppFirestore(),
    Collections.clubs,
    clubId,
    Collections.feeSeasons,
    seasonId,
    Collections.memberFees,
    memberId,
    Collections.paymentEvents,
  );
}

export function memberFeeRef(clubId: string, seasonId: string, memberId: string) {
  return doc(
    getAppFirestore(),
    Collections.clubs,
    clubId,
    Collections.feeSeasons,
    seasonId,
    Collections.memberFees,
    memberId,
  );
}

export function feeSeasonRef(clubId: string, seasonId: string) {
  return doc(
    getAppFirestore(),
    Collections.clubs,
    clubId,
    Collections.feeSeasons,
    seasonId,
  );
}

export function currentUid(): string {
  const uid = getFirebaseAuth().currentUser?.uid;
  if (!uid) throw new Error("Non connecté");
  return uid;
}
