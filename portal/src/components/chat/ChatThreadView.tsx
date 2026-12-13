"use client";

import { useEffect, useMemo, useState, type ReactNode } from "react";
import { ConversationInfoPanel } from "@/components/chat/ConversationInfoPanel";
import { CreatePollSheet } from "@/components/chat/CreatePollSheet";
import { PollVotesPanel } from "@/components/chat/PollVotesPanel";
import { Composer } from "@/components/chat/thread/Composer";
import { ImageLightbox } from "@/components/chat/thread/ImageLightbox";
import { MessageActionsPopover } from "@/components/chat/thread/MessageActionsPopover";
import { ThreadHeader } from "@/components/chat/thread/ThreadHeader";
import { ThreadMessageList } from "@/components/chat/thread/ThreadMessageList";
import { ThreadSearchBar } from "@/components/chat/thread/ThreadSearchBar";
import { useComposer } from "@/components/chat/thread/useComposer";
import { useMarkReadWhenVisible } from "@/components/chat/thread/useMarkReadWhenVisible";
import { useMessageActions } from "@/components/chat/thread/useMessageActions";
import { useNewMessageAnnouncement } from "@/components/chat/thread/useNewMessageAnnouncement";
import { usePendingMessages } from "@/components/chat/thread/usePendingMessages";
import { useThreadAvatarUpload } from "@/components/chat/thread/useThreadAvatarUpload";
import { useThreadMessages } from "@/components/chat/thread/useThreadMessages";
import { useThreadPanels } from "@/components/chat/thread/useThreadPanels";
import { useThreadParticipants } from "@/components/chat/thread/useThreadParticipants";
import { useThreadPrefs } from "@/components/chat/thread/useThreadPrefs";
import { useThreadScroll } from "@/components/chat/thread/useThreadScroll";
import { useThreadSearch } from "@/components/chat/thread/useThreadSearch";
import { formatParticipantPreview } from "@/lib/chat/conversationParticipants";
import { useChatOptional } from "@/lib/chat/ChatProvider";
import { useAuth } from "@/lib/firebase/AuthProvider";
import {
  canWriteToConversation,
  renameConversation,
} from "@/lib/firebase/chatService";
import {
  chatDisplayTitle,
  chatStateDocId,
  canEditGroupAvatar,
  isGroupConversation,
  readonlyHintFor,
  type ChatUserState,
} from "@/lib/firebase/chatTypes";
import { useDialogA11y } from "@/lib/ui/useDialogA11y";
import styles from "./ChatThreadView.module.css";
import { chatCopy } from "@/lib/copy/chatCopy";

type ChatThreadViewProps = {
  clubId: string;
  conversationId: string;
  clubBadge: string | null;
  chatState?: ChatUserState;
  compact?: boolean;
  /** `false` quand la vue reste montée mais masquée (page keep-alive) : pas de `markRead`. */
  isActive?: boolean;
  onClose?: () => void;
  onMaximize?: () => void;
  /** Retour à la liste (page Messages sur mobile, fil en plein écran). */
  onBack?: () => void;
  headerExtra?: ReactNode;
  clubName?: string;
  clubColor?: string | null;
};

/**
 * Vue thread partagée (fenêtre flottante + page messages) :
 * messages, envoi texte/photo/sondage, réactions, infos, mute, favoris, rename.
 * Composition : la logique vit dans les hooks `thread/use*`, le rendu dans
 * les composants `thread/*`.
 */
export function ChatThreadView({
  clubId,
  conversationId,
  clubBadge,
  chatState,
  compact = false,
  isActive = true,
  onClose,
  onMaximize,
  onBack,
  headerExtra,
  clubName,
  clubColor,
}: ChatThreadViewProps) {
  const { user, profile, accessByClub } = useAuth();
  // Droits dans le club (`null` : parent seul, pas de fiche).
  const clubAccess = accessByClub[clubId] ?? null;
  const viewerUid = user?.uid;
  const chat = useChatOptional();
  const inboxPeerName =
    chat?.dmPeerNameByKey[chatStateDocId(clubId, conversationId)] ?? null;
  const inboxConversation =
    chat?.conversations.find(
      (entry) => entry.clubId === clubId && entry.id === conversationId,
    ) ?? null;
  const [lightboxUrl, setLightboxUrl] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);

  const lightboxRef = useDialogA11y({
    onClose: () => setLightboxUrl(null),
    enabled: Boolean(lightboxUrl),
  });

  const pendingStore = usePendingMessages({ clubId, conversationId });

  const thread = useThreadMessages({
    clubId,
    conversationId,
    inboxConversation,
    chatState,
    viewerUid,
    pending: pendingStore.pending,
  });
  const { conversation, messages } = thread;

  useEffect(() => {
    setLightboxUrl(null);
  }, [clubId, conversationId]);

  const {
    participants,
    allParticipants,
    participantsLoading,
    roleByUid,
    peopleByUid,
    replyAuthorLabel,
  } = useThreadParticipants({
    clubId,
    conversation,
    viewerUid,
    previewSenderByKey: chat?.previewSenderByKey,
    userDisplayNameByUid: chat?.userDisplayNameByUid,
    inboxPeerName,
  });

  const announcement = useNewMessageAnnouncement({
    messages,
    loaded: thread.status !== "loading",
    viewerUid,
    authorLabel: replyAuthorLabel,
  });

  const scroll = useThreadScroll({
    clubId,
    conversationId,
    messages,
    onNearTop: () => {
      if (!thread.hasMoreOlder || thread.loadingOlder) return;
      void loadOlderMessages();
    },
  });

  /** Charge l’historique en gardant la position de lecture. */
  function loadOlderMessages() {
    return thread.loadOlder({
      beforePrepend: scroll.preserveScrollOnPrepend,
      setError,
    });
  }

  useMarkReadWhenVisible({
    uid: viewerUid,
    clubId,
    conversationId,
    messages,
    isActive,
  });

  const readonlyHint = readonlyHintFor(conversation);
  const canWrite = useMemo(() => {
    if (!conversation || !user) return false;
    return canWriteToConversation({
      conversation,
      uid: user.uid,
      access: clubAccess,
    });
  }, [conversation, user, clubAccess]);

  const canPoll =
    canWrite && conversation != null && isGroupConversation(conversation);
  const isGroup = conversation ? isGroupConversation(conversation) : false;
  const canChangeGroupAvatar = conversation
    ? canEditGroupAvatar(conversation)
    : false;
  const muted = chatState?.muted ?? false;
  const favorite = chatState?.favorite ?? false;
  const senderFirstName =
    profile?.firstName?.trim() ||
    profile?.displayName?.trim().split(/\s+/)[0] ||
    "";
  // Badge écrit sur l’aperçu : badge de la fiche, `member` sans badge,
  // `parent` sans fiche (mêmes valeurs que l’app).
  const senderRole =
    clubBadge ||
    (clubAccess
      ? "member"
      : "parent");
  const title = conversation
    ? chatDisplayTitle(conversation, {
        peerDisplayName:
          (!isGroup && participants.length > 0
            ? participants[0]?.displayName
            : null) || inboxPeerName,
      })
    : chatCopy.conversationFallbackTitle;
  const membersPreview = formatParticipantPreview(participants);
  const showMembersPreviewSlot =
    (conversation?.participantUids.length ?? 0) > 0;

  const search = useThreadSearch({
    clubId,
    conversationId,
    messages,
    scrollToMessage: scroll.scrollToMessage,
  });

  const composer = useComposer({
    clubId,
    conversationId,
    uid: viewerUid,
    canWrite,
    senderFirstName,
    senderRole,
    pendingQueue: pendingStore,
    setError,
    onSendStart: scroll.forceScrollOnNextMessage,
    onSendFailed: scroll.cancelForcedScroll,
  });

  const actions = useMessageActions({
    clubId,
    conversationId,
    uid: viewerUid,
    messagesRef: scroll.messagesRef,
    messageRefs: scroll.messageRefs,
    setError,
    onReply: composer.startReply,
    onEdit: composer.startEdit,
  });

  const panels = useThreadPanels({
    clubId,
    conversationId,
    messages,
    onCloseAttach: () => composer.setAttachOpen(false),
  });

  const prefs = useThreadPrefs({
    clubId,
    conversationId,
    muted,
    favorite,
    onError: setError,
  });

  const avatarUpload = useThreadAvatarUpload({
    clubId,
    conversationId,
    onCloseMenu: () => panels.setMenuOpen(false),
    onError: setError,
  });

  function openSearch() {
    panels.setMenuOpen(false);
    panels.setInfoOpen(false);
    search.setSearchOpen(true);
  }

  async function handleRetrySend(messageId: string) {
    setError(null);
    scroll.forceScrollOnNextMessage();
    try {
      await pendingStore.retry(messageId);
    } catch {
      scroll.cancelForcedScroll();
      setError(chatCopy.sendFailed);
    }
  }

  async function handleRename(nextTitle: string) {
    await renameConversation({
      clubId,
      conversationId,
      titleOverride: nextTitle,
    });
  }

  const { actionMessage } = actions;

  return (
    <div
      className={`${styles.root}${compact ? ` ${styles.rootCompact}` : ""}${panels.sidePanelOpen ? ` ${styles.rootWithInfo}` : ""}`}
      data-info-open={panels.sidePanelOpen ? "true" : undefined}
    >
      <div className={styles.chatColumn}>
      <ThreadHeader
        conversation={conversation}
        clubColor={clubColor}
        title={title}
        favorite={favorite}
        muted={muted}
        headerExtra={headerExtra}
        showMembersPreviewSlot={showMembersPreviewSlot}
        membersPreview={membersPreview}
        isGroup={isGroup}
        canChangeGroupAvatar={canChangeGroupAvatar}
        canPoll={canPoll}
        menuOpen={panels.menuOpen}
        onToggleMenu={() => panels.setMenuOpen((open) => !open)}
        onCloseMenu={() => panels.setMenuOpen(false)}
        onBack={onBack}
        onOpenInfo={panels.openInfo}
        onOpenSearch={openSearch}
        onToggleMute={() => {
          panels.setMenuOpen(false);
          void prefs.handleToggleMute();
        }}
        onToggleFavorite={() => {
          panels.setMenuOpen(false);
          void prefs.handleToggleFavorite();
        }}
        onChangeAvatar={avatarUpload.openChangeAvatarFromMenu}
        onCreatePoll={panels.openCreatePoll}
        onMaximize={onMaximize}
        onClose={onClose}
      />

      {search.searchOpen ? (
        <ThreadSearchBar
          query={search.searchQuery}
          matchCount={search.searchMatches.length}
          position={search.position}
          onQueryChange={search.setSearchQuery}
          onStep={search.stepMatch}
          onClose={search.closeSearch}
        />
      ) : null}

      <ThreadMessageList
        thread={thread}
        scroll={scroll}
        search={search}
        actions={actions}
        composer={composer}
        viewerUid={viewerUid}
        isGroup={isGroup}
        conversation={conversation}
        title={title}
        clubName={clubName}
        clubColor={clubColor}
        participants={participants}
        canWrite={canWrite}
        replyAuthorLabel={replyAuthorLabel}
        roleByUid={roleByUid}
        peopleByUid={peopleByUid}
        loadOlderMessages={loadOlderMessages}
        openPollVotes={panels.openPollVotes}
        onOpenInfo={() => panels.openInfo()}
        onRetrySend={(messageId) => void handleRetrySend(messageId)}
        onOpenImage={setLightboxUrl}
      />

      {/* Seule zone live du fil : les messages reçus, pas tout le log. */}
      <p className="sr-only" role="status" aria-live="polite">
        {announcement}
      </p>

      {error ? (
        <p className={styles.error} role="alert">
          {error}
        </p>
      ) : null}

      {canWrite ? (
        <Composer
          draft={composer.draft}
          onDraftChange={composer.setDraft}
          inputRef={composer.inputRef}
          replyTarget={composer.replyTarget}
          onCancelReply={() => composer.setReplyTarget(null)}
          replyAuthorLabel={replyAuthorLabel}
          editingMessage={composer.editingMessage}
          savingEdit={composer.savingEdit}
          onCancelEdit={composer.cancelEdit}
          attachOpen={composer.attachOpen}
          onToggleAttach={() => composer.setAttachOpen((open) => !open)}
          onPickPhoto={() => {
            composer.setAttachOpen(false);
            composer.fileInputRef.current?.click();
          }}
          canPoll={canPoll}
          onCreatePoll={panels.openCreatePoll}
          attachWrapRef={composer.attachWrapRef}
          attachMenuRef={composer.attachMenuRef}
          fileInputRef={composer.fileInputRef}
          onImageChange={(e) => void composer.handleImage(e)}
          onPaste={composer.handlePaste}
          onSend={(e) => void composer.handleSend(e)}
        />
      ) : readonlyHint ? (
        <p className={styles.readonly}>{readonlyHint}</p>
      ) : null}
      {canChangeGroupAvatar ? (
        <input
          ref={avatarUpload.avatarMenuInputRef}
          type="file"
          accept="image/*"
          hidden
          onChange={(e) => void avatarUpload.handleAvatarMenuFileChange(e)}
        />
      ) : null}

      </div>

      {panels.pollOpen ? (
        <CreatePollSheet
          onClose={() => panels.setPollOpen(false)}
          onSubmit={async (payload) => {
            if (!user) return;
            await composer.sendPoll(payload);
            panels.setPollOpen(false);
          }}
        />
      ) : panels.pollVotesMessage ? (
        <PollVotesPanel
          message={panels.pollVotesMessage}
          participants={allParticipants}
          participantCount={
            conversation?.participantUids.length ?? allParticipants.length
          }
          onClose={() => panels.setPollVotesMessageId(null)}
        />
      ) : panels.infoOpen && conversation ? (
        <ConversationInfoPanel
          key={`${conversation.id}-${panels.infoRenameOpen ? "rename" : "info"}`}
          conversation={conversation}
          messages={messages}
          participants={participants}
          participantsLoading={participantsLoading}
          clubName={clubName}
          clubColor={clubColor}
          muted={muted}
          favorite={favorite}
          onClose={() => {
            panels.setInfoOpen(false);
            panels.setInfoRenameOpen(false);
          }}
          onSearch={openSearch}
          onToggleMute={() => {
            panels.setMenuOpen(false);
            void prefs.handleToggleMute();
          }}
          onToggleFavorite={() => {
            panels.setMenuOpen(false);
            void prefs.handleToggleFavorite();
          }}
          onRename={handleRename}
          onChangeAvatar={avatarUpload.handleChangeAvatar}
          initialRenameOpen={panels.infoRenameOpen}
        />
      ) : null}

      {actionMessage ? (
        <MessageActionsPopover
          message={actionMessage}
          layout={actions.actionLayout}
          overlayRef={actions.actionOverlayRef}
          viewerUid={viewerUid}
          canWrite={canWrite}
          onClose={actions.closeActions}
          onReaction={(emoji) => void actions.handleReaction(actionMessage, emoji)}
          onReply={() => actions.startReply(actionMessage)}
          onCopy={() => void actions.handleCopy(actionMessage)}
          onEdit={() => actions.openEdit(actionMessage)}
          onDelete={() => void actions.handleDelete(actionMessage)}
        />
      ) : null}

      {lightboxUrl ? (
        <ImageLightbox
          overlayRef={lightboxRef}
          url={lightboxUrl}
          onClose={() => setLightboxUrl(null)}
        />
      ) : null}
    </div>
  );
}
