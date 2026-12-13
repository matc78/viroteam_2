import {
  doc,
  getDoc,
  runTransaction,
  serverTimestamp,
  writeBatch,
} from "firebase/firestore";
import { toggleReactionUid } from "@/lib/chat/reactionToggle";
import { isAllowedReactionEmoji } from "@/components/chat/emojiCatalog";
import { conversationsCol, messagesCol, db } from "./chatRefs";
import { parseUidListsMap, stringList } from "./chatParsing";
import { conversationPreviewUpdate, previewText } from "./chatMessages";
import {
  ChatMessageTypes,
  Fields,
} from "./constants";
import { type ChatPollOption } from "./chatTypes";

/** Crée un sondage (groupes / canaux — pas les DM 1:1). */
export async function sendPollMessage(params: {
  clubId: string;
  conversationId: string;
  senderUid: string;
  question: string;
  optionTexts: string[];
  allowMultiple?: boolean;
  senderFirstName?: string | null;
  senderRole?: string | null;
}): Promise<void> {
  const trimmedQuestion = params.question.trim();
  const options = params.optionTexts
    .map((text) => text.trim())
    .filter((text) => text.length > 0);
  if (!trimmedQuestion || options.length < 2) {
    throw new Error("Sondage : question + au moins 2 options.");
  }
  if (options.length > 12) {
    throw new Error("Sondage : 12 options max.");
  }

  const convDoc = await getDoc(
    doc(conversationsCol(params.clubId), params.conversationId),
  );
  const convData = convDoc.data();
  const participants = stringList(convData?.[Fields.participantUids]);
  // Aligné règles Firestore : `participantUids.size() > 2`.
  if (participants.length <= 2) {
    throw new Error("Les sondages sont réservés aux groupes (> 2).");
  }

  const pollOptions: ChatPollOption[] = [];
  const pollVotes: Record<string, string[]> = {};
  options.forEach((text, index) => {
    const id = `o${index}`;
    pollOptions.push({ id, text });
    pollVotes[id] = [];
  });

  const messageRef = doc(messagesCol(params.clubId, params.conversationId));
  const preview = previewText(`📊 ${trimmedQuestion}`);
  const batch = writeBatch(db());
  batch.set(messageRef, {
    [Fields.type]: ChatMessageTypes.poll,
    [Fields.text]: trimmedQuestion,
    [Fields.pollQuestion]: trimmedQuestion,
    [Fields.pollOptions]: pollOptions,
    [Fields.pollVotes]: pollVotes,
    [Fields.pollAllowMultiple]: params.allowMultiple ?? false,
    [Fields.senderUid]: params.senderUid,
    [Fields.createdAt]: serverTimestamp(),
    [Fields.reactions]: {},
  });
  batch.update(
    doc(conversationsCol(params.clubId), params.conversationId),
    conversationPreviewUpdate({
      preview,
      senderUid: params.senderUid,
      senderFirstName: params.senderFirstName,
      senderRole: params.senderRole,
    }),
  );
  await batch.commit();
}

/** Vote (ou retire le vote) sur une option de sondage. */
export async function votePollOption(params: {
  clubId: string;
  conversationId: string;
  messageId: string;
  optionId: string;
  uid: string;
}): Promise<void> {
  const ref = doc(
    messagesCol(params.clubId, params.conversationId),
    params.messageId,
  );
  await runTransaction(db(), async (tx) => {
    const snap = await tx.get(ref);
    const data = snap.data() ?? {};
    if (data[Fields.type] !== ChatMessageTypes.poll) {
      throw new Error("Pas un sondage");
    }
    if (data[Fields.deletedAt] != null) {
      throw new Error("Sondage supprimé");
    }

    const allowMultiple = Boolean(data[Fields.pollAllowMultiple]);
    const votes = parseUidListsMap(data[Fields.pollVotes]);
    const currentlySelected =
      votes[params.optionId]?.includes(params.uid) ?? false;
    // Déjà voté (ou heure déjà suivie) → l’heure posée est une modification.
    const previousTimes = data[Fields.pollVoteTimes];
    const edited =
      Object.values(votes).some((voters) => voters.includes(params.uid)) ||
      (previousTimes != null &&
        typeof previousTimes === "object" &&
        params.uid in previousTimes);

    if (allowMultiple) {
      const list = [...(votes[params.optionId] ?? [])];
      if (currentlySelected) {
        const next = list.filter((id) => id !== params.uid);
        if (next.length === 0) delete votes[params.optionId];
        else votes[params.optionId] = next;
      } else {
        votes[params.optionId] = [...list, params.uid];
      }
    } else {
      for (const key of Object.keys(votes)) {
        const list = (votes[key] ?? []).filter((id) => id !== params.uid);
        if (list.length === 0) delete votes[key];
        else votes[key] = list;
      }
      if (!currentlySelected) {
        votes[params.optionId] = [
          ...(votes[params.optionId] ?? []),
          params.uid,
        ];
      }
    }

    tx.update(ref, {
      [Fields.pollVotes]: votes,
      // Chemin pointé : seule mon entrée change (règles Firestore).
      [`${Fields.pollVoteTimes}.${params.uid}`]: {
        at: serverTimestamp(),
        edited,
      },
    });
  });
}

/** Toggle réaction emoji. */
export async function toggleReaction(params: {
  clubId: string;
  conversationId: string;
  messageId: string;
  emoji: string;
  uid: string;
}): Promise<void> {
  if (!isAllowedReactionEmoji(params.emoji)) {
    throw new Error("Réaction non autorisée.");
  }
  const ref = doc(
    messagesCol(params.clubId, params.conversationId),
    params.messageId,
  );
  await runTransaction(db(), async (tx) => {
    const snap = await tx.get(ref);
    const data = snap.data() ?? {};
    const reactions = toggleReactionUid(
      parseUidListsMap(data[Fields.reactions]),
      params.emoji,
      params.uid,
    );
    tx.update(ref, { [Fields.reactions]: reactions });
  });
}
