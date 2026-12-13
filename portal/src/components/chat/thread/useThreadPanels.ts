"use client";

import { useEffect, useMemo, useState } from "react";
import type { useThreadMessages } from "@/components/chat/thread/useThreadMessages";
import { ChatMessageTypes } from "@/lib/firebase/constants";
import { isChatMessageDeleted } from "@/lib/firebase/chatTypes";

type ThreadMessages = ReturnType<typeof useThreadMessages>["messages"];

type UseThreadPanelsParams = {
  clubId: string;
  conversationId: string;
  messages: ThreadMessages;
  /** Ferme le menu pièces jointes du composer (ouverture du sondage). */
  onCloseAttach: () => void;
};

/**
 * Panneaux latéraux du fil (infos, sondage, votes de sondage) et menu de
 * l'en-tête : états d'ouverture, réinitialisation au changement de fil,
 * dérivation du message de sondage affiché.
 */
export function useThreadPanels({
  clubId,
  conversationId,
  messages,
  onCloseAttach,
}: UseThreadPanelsParams) {
  const [menuOpen, setMenuOpen] = useState(false);
  const [pollOpen, setPollOpen] = useState(false);
  const [infoOpen, setInfoOpen] = useState(false);
  const [infoRenameOpen, setInfoRenameOpen] = useState(false);
  const [pollVotesMessageId, setPollVotesMessageId] = useState<string | null>(
    null,
  );

  useEffect(() => {
    setInfoOpen(false);
    setInfoRenameOpen(false);
    setPollVotesMessageId(null);
    setPollOpen(false);
    setMenuOpen(false);
  }, [clubId, conversationId]);

  function openInfo(options?: { rename?: boolean }) {
    setMenuOpen(false);
    setPollVotesMessageId(null);
    setPollOpen(false);
    setInfoRenameOpen(Boolean(options?.rename));
    setInfoOpen(true);
  }

  function openPollVotes(messageId: string) {
    setMenuOpen(false);
    setInfoOpen(false);
    setInfoRenameOpen(false);
    setPollOpen(false);
    setPollVotesMessageId(messageId);
  }

  function openCreatePoll() {
    setMenuOpen(false);
    onCloseAttach();
    setInfoOpen(false);
    setInfoRenameOpen(false);
    setPollVotesMessageId(null);
    setPollOpen(true);
  }

  const pollVotesMessage = useMemo(() => {
    if (!pollVotesMessageId) return null;
    return (
      messages.find(
        (message) =>
          message.id === pollVotesMessageId &&
          message.type === ChatMessageTypes.poll &&
          !isChatMessageDeleted(message),
      ) ?? null
    );
  }, [messages, pollVotesMessageId]);

  useEffect(() => {
    if (pollVotesMessageId && !pollVotesMessage) {
      setPollVotesMessageId(null);
    }
  }, [pollVotesMessageId, pollVotesMessage]);

  const sidePanelOpen =
    infoOpen || pollOpen || pollVotesMessage != null;

  return {
    menuOpen,
    setMenuOpen,
    infoOpen,
    setInfoOpen,
    infoRenameOpen,
    setInfoRenameOpen,
    pollOpen,
    setPollOpen,
    pollVotesMessageId,
    setPollVotesMessageId,
    openInfo,
    openPollVotes,
    openCreatePoll,
    pollVotesMessage,
    sidePanelOpen,
  };
}
