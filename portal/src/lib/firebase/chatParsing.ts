import type { DocumentData } from "firebase/firestore";
import {
  ChatMessageTypes,
  ChatWritePolicies,
  Fields,
} from "./constants";
import { parseParticipantProfiles } from "@/lib/chat/participantProfiles";
import {
  type ChatConversation,
  type ChatMessage,
  type ChatPollOption,
} from "./chatTypes";
import { toDate } from "./types";

export function stringList(raw: unknown): string[] {
  if (!Array.isArray(raw)) return [];
  return raw
    .filter((item): item is string => typeof item === "string" && item.length > 0);
}

export function parseUidListsMap(raw: unknown): Record<string, string[]> {
  if (!raw || typeof raw !== "object") return {};
  const out: Record<string, string[]> = {};
  for (const [key, value] of Object.entries(raw as Record<string, unknown>)) {
    if (!key || !Array.isArray(value)) continue;
    out[key] = value.filter(
      (item): item is string => typeof item === "string",
    );
  }
  return out;
}

function parsePollOptions(raw: unknown): ChatPollOption[] {
  if (!Array.isArray(raw)) return [];
  const out: ChatPollOption[] = [];
  for (const item of raw) {
    if (!item || typeof item !== "object") continue;
    const map = item as Record<string, unknown>;
    const id = String(map.id ?? "").trim();
    const text = String(map.text ?? "").trim();
    if (!id || !text) continue;
    out.push({ id, text });
  }
  return out;
}

/** Parse un document conversation. */
export function parseChatConversation(
  clubId: string,
  id: string,
  data: DocumentData,
): ChatConversation {
  return {
    id,
    clubId,
    type: String(data[Fields.type] ?? "team"),
    title: String(data[Fields.title] ?? ""),
    titleOverride:
      typeof data[Fields.titleOverride] === "string"
        ? data[Fields.titleOverride]
        : null,
    avatarUrl:
      typeof data[Fields.avatarUrl] === "string" ? data[Fields.avatarUrl] : null,
    systemKey:
      typeof data[Fields.systemKey] === "string" ? data[Fields.systemKey] : null,
    teamId: typeof data[Fields.teamId] === "string" ? data[Fields.teamId] : null,
    categoryKey:
      typeof data[Fields.categoryKey] === "string"
        ? data[Fields.categoryKey]
        : null,
    participantUids: stringList(data[Fields.participantUids]),
    participantProfiles: parseParticipantProfiles(
      data[Fields.participantProfiles],
    ),
    writePolicy: String(data[Fields.writePolicy] ?? ChatWritePolicies.open),
    lastMessageAt: toDate(data[Fields.lastMessageAt]),
    lastMessagePreview: String(data[Fields.lastMessagePreview] ?? ""),
    lastSenderUid:
      typeof data[Fields.lastSenderUid] === "string"
        ? data[Fields.lastSenderUid]
        : null,
    lastSenderFirstName:
      typeof data[Fields.lastSenderFirstName] === "string"
        ? data[Fields.lastSenderFirstName]
        : null,
    lastSenderRole:
      typeof data[Fields.lastSenderRole] === "string"
        ? data[Fields.lastSenderRole]
        : null,
    createdAt: toDate(data[Fields.createdAt]),
    updatedAt: toDate(data[Fields.updatedAt]),
  };
}

/** Parse un document message. */
export function parseChatMessage(
  clubId: string,
  conversationId: string,
  id: string,
  data: DocumentData,
): ChatMessage {
  const textRaw = data[Fields.text] ?? data[Fields.message];
  return {
    id,
    clubId,
    conversationId,
    type: String(data[Fields.type] ?? ChatMessageTypes.text),
    text: typeof textRaw === "string" ? textRaw : null,
    storagePath:
      typeof data[Fields.storagePath] === "string"
        ? data[Fields.storagePath]
        : null,
    downloadUrl:
      typeof data[Fields.downloadUrl] === "string"
        ? data[Fields.downloadUrl]
        : null,
    thumbUrl:
      typeof data[Fields.thumbUrl] === "string"
        ? data[Fields.thumbUrl]
        : null,
    width: typeof data[Fields.width] === "number" ? data[Fields.width] : null,
    height:
      typeof data[Fields.height] === "number" ? data[Fields.height] : null,
    senderUid: String(data[Fields.senderUid] ?? ""),
    createdAt: toDate(data[Fields.createdAt]) ?? new Date(),
    deletedAt: toDate(data[Fields.deletedAt]),
    deletedByUid:
      typeof data[Fields.deletedByUid] === "string"
        ? data[Fields.deletedByUid]
        : null,
    editedAt: toDate(data[Fields.editedAt]),
    reactions: parseUidListsMap(data[Fields.reactions]),
    pollQuestion:
      typeof data[Fields.pollQuestion] === "string"
        ? data[Fields.pollQuestion]
        : null,
    pollOptions: parsePollOptions(data[Fields.pollOptions]),
    pollVotes: parseUidListsMap(data[Fields.pollVotes]),
    pollAllowMultiple: Boolean(data[Fields.pollAllowMultiple]),
    replyToMessageId:
      typeof data[Fields.replyToMessageId] === "string"
        ? data[Fields.replyToMessageId]
        : null,
    replyToText:
      typeof data[Fields.replyToText] === "string"
        ? data[Fields.replyToText]
        : null,
    replyToSenderUid:
      typeof data[Fields.replyToSenderUid] === "string"
        ? data[Fields.replyToSenderUid]
        : null,
  };
}
