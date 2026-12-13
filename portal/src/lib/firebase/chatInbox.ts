import {
  can,
  canWriteStaffChannels,
  type ClubAccess,
} from "@/lib/auth/permissions";
import { effectiveUnreadCount } from "@/lib/chat/conversationUnread";
import { chatStateDocId, type ChatConversation, type ChatUserState } from "./chatTypes";
import { ChatWritePolicies } from "./constants";

/**
 * Somme des non-lus hors conversations mutées.
 * Avec [conversations] + [viewerUid], applique le même fallback inbox
 * (`lastMessageAt > lastReadAt`) que les tuiles.
 */
export function totalUnreadCount(
  states: Record<string, ChatUserState>,
  conversations?: ChatConversation[],
  viewerUid?: string | null,
): number {
  if (!conversations?.length) {
    let total = 0;
    for (const state of Object.values(states)) {
      if (state.muted) continue;
      total += Math.max(0, state.unreadCount);
    }
    return total;
  }
  let total = 0;
  for (const conversation of conversations) {
    total += effectiveUnreadCount({
      conversation,
      chatState: states[chatStateDocId(conversation.clubId, conversation.id)],
      viewerUid,
    });
  }
  return total;
}

/**
 * True si l’utilisateur peut écrire selon `writePolicy` et ses droits dans
 * le club (mêmes conditions que les règles Firestore) : `admins_only` →
 * droit `manageChat` ; `coaches_and_admins` → `manageChat` ou coach
 * d’équipe. Parent participant (`access` null) : seulement `open`.
 */
export function canWriteToConversation(params: {
  conversation: ChatConversation;
  uid: string;
  access: ClubAccess | null;
}): boolean {
  const { conversation, uid, access } = params;
  if (!conversation.participantUids.includes(uid)) return false;
  switch (conversation.writePolicy) {
    case ChatWritePolicies.adminsOnly:
      return access !== null && can(access, "manageChat");
    case ChatWritePolicies.coachesAndAdmins:
      return access !== null && canWriteStaffChannels(access);
    default:
      return true;
  }
}

/**
 * Trie l’inbox : favoris en tête, puis date du dernier message.
 */
export function sortInboxConversations(
  conversations: ChatConversation[],
  chatStates: Record<string, ChatUserState>,
): ChatConversation[] {
  const sorted = [...conversations];
  sorted.sort((a, b) => {
    const aFav = chatStates[chatStateDocId(a.clubId, a.id)]?.favorite ? 1 : 0;
    const bFav = chatStates[chatStateDocId(b.clubId, b.id)]?.favorite ? 1 : 0;
    if (aFav !== bFav) return bFav - aFav;
    const aAt = a.lastMessageAt?.getTime() ?? a.createdAt?.getTime() ?? 0;
    const bAt = b.lastMessageAt?.getTime() ?? b.createdAt?.getTime() ?? 0;
    return bAt - aAt;
  });
  return sorted;
}
