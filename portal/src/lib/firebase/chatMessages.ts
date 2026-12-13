import {
  doc,
  serverTimestamp,
  updateDoc,
  writeBatch,
} from "firebase/firestore";
import { prepareChatImageUpload } from "@/lib/chat/createImageThumbnail";
import { conversationsCol, messagesCol, db } from "./chatRefs";
import {
  ChatMessageTypes,
  Fields,
} from "./constants";
import { uploadImageAtPath } from "./storage";

type ReplyPayload = {
  replyToMessageId?: string | null;
  replyToText?: string | null;
  replyToSenderUid?: string | null;
};

function replyFields(payload: ReplyPayload): Record<string, string> {
  const messageId = payload.replyToMessageId?.trim() ?? "";
  const text = payload.replyToText?.trim() ?? "";
  const senderUid = payload.replyToSenderUid?.trim() ?? "";
  if (!messageId || !text || !senderUid) return {};
  return {
    [Fields.replyToMessageId]: messageId,
    [Fields.replyToText]: text,
    [Fields.replyToSenderUid]: senderUid,
  };
}

export function previewText(text: string): string {
  return text.length > 120 ? `${text.slice(0, 117)}…` : text;
}

/** Champs preview conversation à écrire à l’envoi d’un message. */
export function conversationPreviewUpdate(params: {
  preview: string;
  senderUid: string;
  senderFirstName?: string | null;
  senderRole?: string | null;
}): Record<string, unknown> {
  const firstName = params.senderFirstName?.trim() ?? "";
  const role = params.senderRole?.trim() ?? "";
  return {
    [Fields.lastMessageAt]: serverTimestamp(),
    [Fields.lastMessagePreview]: params.preview,
    [Fields.lastSenderUid]: params.senderUid,
    ...(firstName
      ? { [Fields.lastSenderFirstName]: firstName }
      : {}),
    ...(role ? { [Fields.lastSenderRole]: role } : {}),
    [Fields.updatedAt]: serverTimestamp(),
  };
}

/**
 * Réserve l’id Firestore d’un futur message (envoi optimiste : le message
 * local et le doc écrit partagent cet id, ce qui permet de dédoublonner).
 */
export function reserveChatMessageId(
  clubId: string,
  conversationId: string,
): string {
  return doc(messagesCol(clubId, conversationId)).id;
}

/** Ref du message à écrire : id réservé (`messageId`) ou nouvel id. */
function messageDocRef(
  clubId: string,
  conversationId: string,
  messageId?: string,
) {
  const col = messagesCol(clubId, conversationId);
  return messageId ? doc(col, messageId) : doc(col);
}

/**
 * Envoie un message texte et met à jour le preview.
 * `messageId` : id réservé via `reserveChatMessageId` (envoi optimiste).
 */
export async function sendTextMessage(params: {
  clubId: string;
  conversationId: string;
  senderUid: string;
  text: string;
  messageId?: string;
  senderFirstName?: string | null;
  senderRole?: string | null;
} & ReplyPayload): Promise<void> {
  const trimmed = params.text.trim();
  if (!trimmed) return;
  const messageRef = messageDocRef(
    params.clubId,
    params.conversationId,
    params.messageId,
  );
  const batch = writeBatch(db());
  batch.set(messageRef, {
    [Fields.type]: ChatMessageTypes.text,
    [Fields.text]: trimmed,
    [Fields.senderUid]: params.senderUid,
    [Fields.createdAt]: serverTimestamp(),
    [Fields.reactions]: {},
    ...replyFields(params),
  });
  batch.update(
    doc(conversationsCol(params.clubId), params.conversationId),
    conversationPreviewUpdate({
      preview: previewText(trimmed),
      senderUid: params.senderUid,
      senderFirstName: params.senderFirstName,
      senderRole: params.senderRole,
    }),
  );
  await batch.commit();
}

/**
 * Upload photo puis crée le message image.
 * `messageId` : id réservé via `reserveChatMessageId` (envoi optimiste).
 */
export async function sendImageMessage(params: {
  clubId: string;
  conversationId: string;
  senderUid: string;
  bytes: ArrayBuffer;
  contentType?: string;
  messageId?: string;
  senderFirstName?: string | null;
  senderRole?: string | null;
} & ReplyPayload): Promise<void> {
  const messageRef = messageDocRef(
    params.clubId,
    params.conversationId,
    params.messageId,
  );
  const prepared = await prepareChatImageUpload(
    params.bytes,
    params.contentType,
  );
  const basePath = `clubs/${params.clubId}/chat/${params.conversationId}/${params.senderUid}/${messageRef.id}`;
  const fullPath = `${basePath}.jpg`;
  const thumbPath = `${basePath}_thumb.jpg`;
  const [downloadUrl, thumbUrl] = await Promise.all([
    uploadImageAtPath({
      path: fullPath,
      bytes: prepared.fullBytes,
      contentType: prepared.contentType,
    }),
    uploadImageAtPath({
      path: thumbPath,
      bytes: prepared.thumbBytes,
      contentType: "image/jpeg",
    }),
  ]);
  const batch = writeBatch(db());
  batch.set(messageRef, {
    [Fields.type]: ChatMessageTypes.image,
    [Fields.storagePath]: fullPath,
    [Fields.downloadUrl]: downloadUrl,
    [Fields.thumbUrl]: thumbUrl,
    [Fields.width]: prepared.width,
    [Fields.height]: prepared.height,
    [Fields.senderUid]: params.senderUid,
    [Fields.createdAt]: serverTimestamp(),
    [Fields.reactions]: {},
    ...replyFields(params),
  });
  batch.update(
    doc(conversationsCol(params.clubId), params.conversationId),
    conversationPreviewUpdate({
      preview: "📷 Photo",
      senderUid: params.senderUid,
      senderFirstName: params.senderFirstName,
      senderRole: params.senderRole,
    }),
  );
  await batch.commit();
}

/** Soft-delete d’un message. */
export async function softDeleteMessage(params: {
  clubId: string;
  conversationId: string;
  messageId: string;
  deletedByUid: string;
}): Promise<void> {
  await updateDoc(
    doc(messagesCol(params.clubId, params.conversationId), params.messageId),
    {
      [Fields.deletedAt]: serverTimestamp(),
      [Fields.deletedByUid]: params.deletedByUid,
    },
  );
}

/** Modifie le texte d’un message (auteur uniquement). */
export async function editTextMessage(params: {
  clubId: string;
  conversationId: string;
  messageId: string;
  text: string;
}): Promise<void> {
  const trimmed = params.text.trim();
  if (!trimmed) return;
  await updateDoc(
    doc(messagesCol(params.clubId, params.conversationId), params.messageId),
    {
      [Fields.text]: trimmed,
      [Fields.editedAt]: serverTimestamp(),
    },
  );
}

