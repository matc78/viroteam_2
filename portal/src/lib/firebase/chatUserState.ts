import type { DocumentData } from "firebase/firestore";
import { doc, serverTimestamp, setDoc } from "firebase/firestore";
import { chatStateCol } from "./chatRefs";
import { chatStateDocId, type ChatUserState } from "./chatTypes";
import { Fields } from "./constants";
import { toDate } from "./types";

/** Parse un document chatState. */
export function parseChatUserState(
  id: string,
  data: DocumentData,
): ChatUserState {
  return {
    id,
    muted: Boolean(data[Fields.muted]),
    favorite: Boolean(data[Fields.favorite]),
    lastReadAt: toDate(data[Fields.lastReadAt]),
    unreadCount: Number(data[Fields.unreadCount] ?? 0) || 0,
  };
}

/** Mute / unmute. */
export async function setMuted(params: {
  uid: string;
  clubId: string;
  conversationId: string;
  muted: boolean;
}): Promise<void> {
  const id = chatStateDocId(params.clubId, params.conversationId);
  await setDoc(
    doc(chatStateCol(params.uid), id),
    {
      [Fields.muted]: params.muted,
      [Fields.updatedAt]: serverTimestamp(),
    },
    { merge: true },
  );
}

/** Ajoute / retire la conversation des favoris. */
export async function setFavorite(params: {
  uid: string;
  clubId: string;
  conversationId: string;
  favorite: boolean;
}): Promise<void> {
  const id = chatStateDocId(params.clubId, params.conversationId);
  await setDoc(
    doc(chatStateCol(params.uid), id),
    {
      [Fields.favorite]: params.favorite,
      [Fields.updatedAt]: serverTimestamp(),
    },
    { merge: true },
  );
}

/** Marque la conversation comme lue. */
export async function markRead(params: {
  uid: string;
  clubId: string;
  conversationId: string;
}): Promise<void> {
  const id = chatStateDocId(params.clubId, params.conversationId);
  await setDoc(
    doc(chatStateCol(params.uid), id),
    {
      [Fields.unreadCount]: 0,
      [Fields.lastReadAt]: serverTimestamp(),
      [Fields.updatedAt]: serverTimestamp(),
    },
    { merge: true },
  );
}
