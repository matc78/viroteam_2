"use client";

import { ChatIcon } from "@/components/chat/ChatIcons";
import { ConversationIntroCard } from "@/components/chat/ConversationIntroCard";
import { MessageBubble } from "@/components/chat/thread/MessageBubble";
import {
  ThreadEmpty,
  ThreadLoadError,
  ThreadSkeleton,
} from "@/components/chat/thread/ThreadStates";
import type { useComposer } from "@/components/chat/thread/useComposer";
import type { useMessageActions } from "@/components/chat/thread/useMessageActions";
import type { useThreadMessages } from "@/components/chat/thread/useThreadMessages";
import type { useThreadParticipants } from "@/components/chat/thread/useThreadParticipants";
import type { useThreadScroll } from "@/components/chat/thread/useThreadScroll";
import type { useThreadSearch } from "@/components/chat/thread/useThreadSearch";
import { chatCopy } from "@/lib/copy/chatCopy";
import { useLoadingActivity } from "@/lib/ui/loadingActivity";
import styles from "@/components/chat/ChatThreadView.module.css";

type ThreadMessageListProps = {
  thread: ReturnType<typeof useThreadMessages>;
  scroll: ReturnType<typeof useThreadScroll>;
  search: ReturnType<typeof useThreadSearch>;
  actions: ReturnType<typeof useMessageActions>;
  composer: ReturnType<typeof useComposer>;
  viewerUid: string | undefined;
  isGroup: boolean;
  conversation: ReturnType<typeof useThreadMessages>["conversation"];
  title: string;
  clubName?: string;
  clubColor?: string | null;
  participants: ReturnType<typeof useThreadParticipants>["participants"];
  canWrite: boolean;
  replyAuthorLabel: ReturnType<typeof useThreadParticipants>["replyAuthorLabel"];
  roleByUid: ReturnType<typeof useThreadParticipants>["roleByUid"];
  peopleByUid: ReturnType<typeof useThreadParticipants>["peopleByUid"];
  loadOlderMessages: () => Promise<void>;
  openPollVotes: (messageId: string) => void;
  onOpenInfo: () => void;
  onRetrySend: (messageId: string) => void;
  onOpenImage: (url: string) => void;
};

/** Viewport des messages du fil : lignes, pagination, retour au plus récent. */
export function ThreadMessageList({
  thread,
  scroll,
  search,
  actions,
  composer,
  viewerUid,
  isGroup,
  conversation,
  title,
  clubName,
  clubColor,
  participants,
  canWrite,
  replyAuthorLabel,
  roleByUid,
  peopleByUid,
  loadOlderMessages,
  openPollVotes,
  onOpenInfo,
  onRetrySend,
  onOpenImage,
}: ThreadMessageListProps) {
  const { messages } = thread;
  const showSkeleton = thread.status === "loading" && messages.length === 0;
  const showLoadError = thread.status === "error" && messages.length === 0;
  useLoadingActivity(thread.loadingOlder);

  return (
    <div className={styles.messagesViewport}>
      <div
        className={`${styles.messages}${composer.dragOver ? ` ${styles.messagesDragOver}` : ""}`}
        ref={scroll.messagesRef}
        role="log"
        aria-live="off"
        aria-label={chatCopy.messagesLogLabel}
        aria-busy={showSkeleton || undefined}
        onDragOver={composer.handleDragOver}
        onDragLeave={composer.handleDragLeave}
        onDrop={(event) => void composer.handleDrop(event)}
      >
        {isGroup && conversation ? (
          <ConversationIntroCard
            conversation={conversation}
            title={title}
            clubName={clubName}
            clubColor={clubColor}
            participants={participants}
            onOpenInfo={onOpenInfo}
          />
        ) : null}
        {thread.hasMoreOlder ? (
          <button
            type="button"
            className={styles.loadMoreBtn}
            disabled={thread.loadingOlder}
            onClick={() => void loadOlderMessages()}
          >
            {thread.loadingOlder ? chatCopy.loading : chatCopy.loadOlderMessages}
          </button>
        ) : null}
        {showSkeleton ? (
          <ThreadSkeleton />
        ) : showLoadError ? (
          <ThreadLoadError onRetry={thread.retry} />
        ) : thread.threadRows.length === 0 ? (
          <ThreadEmpty canWrite={canWrite} />
        ) : (
          thread.threadRows.map((row) => {
            if (row.kind === "date") {
              return (
                <div key={row.id} className={styles.dateChip}>
                  {row.label}
                </div>
              );
            }
            if (row.kind === "unread") {
              return (
                <div key={row.id} className={styles.unreadSeparator}>
                  <span className={styles.unreadSeparatorLine} aria-hidden />
                  <span className={styles.unreadSeparatorLabel}>
                    {chatCopy.unreadSeparatorLabel}
                  </span>
                  <span className={styles.unreadSeparatorLine} aria-hidden />
                </div>
              );
            }
            const message = row.message;
            return (
              <MessageBubble
                key={message.id}
                message={message}
                viewerUid={viewerUid}
                isGroup={isGroup}
                isMatch={search.isSearchMatch(message.id)}
                isCurrentMatch={search.currentMatchId === message.id}
                groupedWithPrevious={row.groupedWithPrevious}
                groupedWithNext={row.groupedWithNext}
                delivery={thread.deliveryById[message.id]}
                reactions={actions.reactionsFor(message)}
                senderRole={roleByUid.get(message.senderUid)}
                peopleByUid={peopleByUid}
                rowRef={(node) => {
                  scroll.messageRefs.current[message.id] = node;
                }}
                replyAuthorLabel={replyAuthorLabel}
                onOpenActions={actions.openMessageActions}
                onBubblePointerDown={actions.onBubblePointerDown}
                onBubblePointerEnd={actions.clearLongPressTimer}
                onQuoteClick={scroll.scrollToMessage}
                onOpenImage={onOpenImage}
                onVote={(target, optionId) =>
                  void actions.handleVote(target, optionId)
                }
                onOpenPollVotes={openPollVotes}
                onToggleReaction={(target, emoji) =>
                  void actions.handleReaction(target, emoji)
                }
                onRetrySend={(messageId) => onRetrySend(messageId)}
              />
            );
          })
        )}
        <div ref={scroll.bottomRef} />
      </div>
      {scroll.awayFromBottom ? (
        <button
          type="button"
          className={`${styles.jumpToLatest}${scroll.newMessagesCount > 0 ? ` ${styles.jumpToLatestUnread}` : ""}`}
          onClick={scroll.jumpToLatest}
        >
          {scroll.newMessagesCount > 0
            ? chatCopy.newMessagesBelow(scroll.newMessagesCount)
            : chatCopy.jumpToLatest}
          <ChatIcon name="chevronDown" size={14} />
        </button>
      ) : null}
    </div>
  );
}
