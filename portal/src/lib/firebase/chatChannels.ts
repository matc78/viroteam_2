import {
  getDocs,
  limit,
  query,
  where,
} from "firebase/firestore";
import {
  createCategoryChannel as createCategoryChannelCallable,
  createCoachDm as createCoachDmCallable,
  ensureClubChatSynced as ensureClubChatSyncedCallable,
} from "./callableService";
import { conversationsCol } from "./chatRefs";
import { Fields } from "./constants";

/** Callable : DM avec coaches / admins. */
export async function createCoachDm(params: {
  clubId: string;
  targetUids: string[];
  teamId?: string;
}): Promise<string> {
  const result = await createCoachDmCallable(params);
  return result.conversationId;
}

/** Callable admin : canal ciblé (catégories / équipes / parents). */
export async function createCategoryChannel(params: {
  clubId: string;
  title: string;
  scopeType: "categories" | "teams" | "parents";
  scopeIds: string[];
  writePolicy?: string;
}): Promise<string> {
  const result = await createCategoryChannelCallable(params);
  return result.conversationId;
}

/** Retrouve une conv système par clé. */
export async function findConversationIdBySystemKey(params: {
  clubId: string;
  systemKey: string;
}): Promise<string | null> {
  const snap = await getDocs(
    query(
      conversationsCol(params.clubId),
      where(Fields.systemKey, "==", params.systemKey),
      limit(1),
    ),
  );
  if (snap.empty) return null;
  return snap.docs[0]!.id;
}

/** Backfill chats système d’un club. */
export async function ensureClubChatSynced(clubId: string): Promise<void> {
  await ensureClubChatSyncedCallable({ clubId });
}

/** Ensure puis retrouve une conv système. */
export async function ensureAndFindConversationId(params: {
  clubId: string;
  systemKey: string;
}): Promise<string | null> {
  const id = await findConversationIdBySystemKey(params);
  if (id) return id;
  await ensureClubChatSynced(params.clubId);
  return findConversationIdBySystemKey(params);
}

/** Best-effort sync de tous les clubs (ouverture inbox). */
export async function ensureClubsChatSynced(clubIds: string[]): Promise<void> {
  await Promise.allSettled(clubIds.map((clubId) => ensureClubChatSynced(clubId)));
}

/** Chemin page messages selon l’espace. */
export function messagesPagePath(
  space: "bureau" | "family",
  thread?: { clubId: string; conversationId: string },
): string {
  const base = space === "family" ? "/family/messages" : "/messages";
  if (!thread) return base;
  const search = new URLSearchParams({
    clubId: thread.clubId,
    conversationId: thread.conversationId,
  });
  return `${base}?${search.toString()}`;
}
