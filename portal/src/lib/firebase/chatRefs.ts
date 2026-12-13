import {
  collection,
  type Firestore,
} from "firebase/firestore";
import { getAppFirestore } from "./app";
import { Collections } from "./constants";

function db(): Firestore {
  return getAppFirestore();
}

function conversationsCol(clubId: string) {
  return collection(
    db(),
    Collections.clubs,
    clubId,
    Collections.conversations,
  );
}

function messagesCol(clubId: string, conversationId: string) {
  return collection(
    conversationsCol(clubId),
    conversationId,
    Collections.chatMessages,
  );
}

function chatStateCol(uid: string) {
  return collection(db(), Collections.users, uid, Collections.chatState);
}

export { db, conversationsCol, messagesCol, chatStateCol };
