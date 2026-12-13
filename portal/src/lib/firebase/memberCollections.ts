import type { DocumentReference } from "firebase/firestore";
import { collection, doc } from "firebase/firestore";
import { getAppFirestore } from "./app";
import { Collections } from "./constants";

export function membersCol(clubId: string) {
  return collection(
    getAppFirestore(),
    Collections.clubs,
    clubId,
    Collections.members,
  );
}

export function invitationsCol(clubId: string) {
  return collection(
    getAppFirestore(),
    Collections.clubs,
    clubId,
    Collections.invitations,
  );
}

export function clubRef(clubId: string): DocumentReference {
  return doc(getAppFirestore(), Collections.clubs, clubId);
}
