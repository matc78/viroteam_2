import type { Unsubscribe } from "firebase/firestore";
import {
  doc,
  getDoc,
  getDocs,
  limit,
  onSnapshot,
  orderBy,
  query,
  startAfter,
  where,
} from "firebase/firestore";
import {
  conversationsCol,
  messagesCol,
  chatStateCol,
} from "./chatRefs";
import {
  parseChatConversation,
  parseChatMessage,
} from "./chatParsing";
import {
  type ChatConversation,
  type ChatMessage,
  type ChatUserState,
} from "./chatTypes";
import { parseChatUserState } from "./chatUserState";
import { Fields } from "./constants";

function sortConversations(list: ChatConversation[]): ChatConversation[] {
  const sorted = [...list];
  sorted.sort((a, b) => {
    const aAt = a.lastMessageAt?.getTime() ?? a.createdAt?.getTime() ?? 0;
    const bAt = b.lastMessageAt?.getTime() ?? b.createdAt?.getTime() ?? 0;
    return bAt - aAt;
  });
  return sorted;
}

/**
 * Écoute les conversations d’un club où uid est participant.
 * @returns Unsubscribe Firestore.
 */
export function watchClubConversations(params: {
  clubId: string;
  uid: string;
  onData: (conversations: ChatConversation[]) => void;
  onError?: (error: Error) => void;
}): Unsubscribe {
  const q = query(
    conversationsCol(params.clubId),
    where(Fields.participantUids, "array-contains", params.uid),
  );
  return onSnapshot(
    q,
    (snap) => {
      const list = snap.docs.map((docSnap) =>
        parseChatConversation(
          params.clubId,
          docSnap.id,
          docSnap.data(),
        ),
      );
      params.onData(sortConversations(list));
    },
    (error) => params.onError?.(error),
  );
}

/**
 * Fusion multi-clubs des conversations (N listeners + merge client).
 * @returns Unsubscribe global.
 */
export function watchInbox(params: {
  uid: string;
  clubIds: string[];
  onData: (conversations: ChatConversation[]) => void;
  onError?: (error: Error) => void;
}): Unsubscribe {
  if (params.clubIds.length === 0) {
    params.onData([]);
    return () => undefined;
  }

  const byClub = new Map<string, ChatConversation[]>();
  const unsubs: Unsubscribe[] = [];

  const emit = () => {
    params.onData(sortConversations([...byClub.values()].flat()));
  };

  for (const clubId of params.clubIds) {
    unsubs.push(
      watchClubConversations({
        clubId,
        uid: params.uid,
        onData: (list) => {
          byClub.set(clubId, list);
          emit();
        },
        onError: params.onError,
      }),
    );
  }

  return () => {
    for (const unsub of unsubs) unsub();
  };
}

/** Écoute une conversation. */
export function watchConversation(params: {
  clubId: string;
  conversationId: string;
  onData: (conversation: ChatConversation | null) => void;
  onError?: (error: Error) => void;
}): Unsubscribe {
  const ref = doc(conversationsCol(params.clubId), params.conversationId);
  return onSnapshot(
    ref,
    (snap) => {
      if (!snap.exists()) {
        params.onData(null);
        return;
      }
      params.onData(
        parseChatConversation(params.clubId, snap.id, snap.data()),
      );
    },
    (error) => params.onError?.(error),
  );
}

const DEFAULT_MESSAGE_WINDOW = 100;

/** Messages récents (ordre chrono croissant pour l’UI). */
export function watchMessages(params: {
  clubId: string;
  conversationId: string;
  messageLimit?: number;
  onData: (messages: ChatMessage[]) => void;
  onError?: (error: Error) => void;
}): Unsubscribe {
  const q = query(
    messagesCol(params.clubId, params.conversationId),
    orderBy(Fields.createdAt, "desc"),
    limit(params.messageLimit ?? DEFAULT_MESSAGE_WINDOW),
  );
  return onSnapshot(
    q,
    (snap) => {
      const list = snap.docs.map((docSnap) =>
        parseChatMessage(
          params.clubId,
          params.conversationId,
          docSnap.id,
          docSnap.data(),
        ),
      );
      params.onData(list.reverse());
    },
    (error) => params.onError?.(error),
  );
}

/** Messages plus anciens qu’un curseur (ordre chrono croissant pour l’UI). */
export async function fetchOlderMessages(params: {
  clubId: string;
  conversationId: string;
  beforeCreatedAt: Date;
  beforeDocId: string;
  limit?: number;
}): Promise<ChatMessage[]> {
  const pageSize = params.limit ?? 50;
  const cursorRef = doc(
    messagesCol(params.clubId, params.conversationId),
    params.beforeDocId,
  );
  const cursorSnap = await getDoc(cursorRef);
  const q = cursorSnap.exists()
    ? query(
        messagesCol(params.clubId, params.conversationId),
        orderBy(Fields.createdAt, "desc"),
        startAfter(cursorSnap),
        limit(pageSize),
      )
    : query(
        messagesCol(params.clubId, params.conversationId),
        orderBy(Fields.createdAt, "desc"),
        startAfter(params.beforeCreatedAt),
        limit(pageSize),
      );
  const snap = await getDocs(q);
  const list = snap.docs.map((docSnap) =>
    parseChatMessage(
      params.clubId,
      params.conversationId,
      docSnap.id,
      docSnap.data(),
    ),
  );
  return list.reverse();
}

/** États mute / unread de l’utilisateur. */
export function watchChatStates(params: {
  uid: string;
  onData: (states: Record<string, ChatUserState>) => void;
  onError?: (error: Error) => void;
}): Unsubscribe {
  return onSnapshot(
    chatStateCol(params.uid),
    (snap) => {
      const map: Record<string, ChatUserState> = {};
      for (const docSnap of snap.docs) {
        map[docSnap.id] = parseChatUserState(docSnap.id, docSnap.data());
      }
      params.onData(map);
    },
    (error) => params.onError?.(error),
  );
}
