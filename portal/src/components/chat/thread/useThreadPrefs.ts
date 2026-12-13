"use client";

import { useAuth } from "@/lib/firebase/AuthProvider";
import { useChatOptional } from "@/lib/chat/ChatProvider";
import { setFavorite, setMuted } from "@/lib/firebase/chatService";
import { chatCopy } from "@/lib/copy/chatCopy";

type UseThreadPrefsParams = {
  clubId: string;
  conversationId: string;
  muted: boolean;
  favorite: boolean;
  onError: (message: string) => void;
};

/**
 * Préférences du fil (mute / favori). Écrit une préférence via le provider
 * (optimiste, annulé si l'écriture échoue), sinon directement.
 */
export function useThreadPrefs({
  clubId,
  conversationId,
  muted,
  favorite,
  onError,
}: UseThreadPrefsParams) {
  const { user } = useAuth();
  const chat = useChatOptional();

  async function writePrefs(prefs: { muted?: boolean; favorite?: boolean }) {
    if (!user) return;
    if (chat) {
      await chat.updateConversationPrefs({ clubId, conversationId, ...prefs });
      return;
    }
    if (prefs.muted !== undefined) {
      await setMuted({ uid: user.uid, clubId, conversationId, muted: prefs.muted });
    }
    if (prefs.favorite !== undefined) {
      await setFavorite({
        uid: user.uid,
        clubId,
        conversationId,
        favorite: prefs.favorite,
      });
    }
  }

  async function handleToggleMute() {
    const next = !muted;
    try {
      await writePrefs({ muted: next });
    } catch {
      onError(next ? chatCopy.muteFailed : chatCopy.unmuteFailed);
    }
  }

  async function handleToggleFavorite() {
    try {
      await writePrefs({ favorite: !favorite });
    } catch {
      onError(chatCopy.favoriteFailed);
    }
  }

  return { handleToggleMute, handleToggleFavorite };
}
