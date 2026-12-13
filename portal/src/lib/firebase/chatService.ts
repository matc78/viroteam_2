/**
 * Service chat (portail admin).
 *
 * Découpé par domaine métier ; ce fichier reste le point d'entrée public :
 * toutes les fonctions et types historiques sont réexportés à l'identique.
 *
 * - `chatRefs` : références de collections Firestore (conversations, messages, chatState).
 * - `chatParsing` : parsing des documents Firestore en vues portail.
 * - `chatQueries` : écoutes temps réel et chargements (conversations, messages, états).
 * - `chatInbox` : non-lus, tri de l'inbox et droit d'écrire.
 * - `chatMessages` : envoi / édition / suppression de messages (texte, image).
 * - `chatInteractions` : sondages et réactions.
 * - `chatUserState` : état utilisateur (mute, favori, lu).
 * - `chatConversationMeta` : renommage et avatar de conversation.
 * - `chatChannels` : canaux système / DM via callables et navigation messages.
 */
export * from "./chatRefs";
export * from "./chatParsing";
export * from "./chatQueries";
export * from "./chatInbox";
export * from "./chatMessages";
export * from "./chatInteractions";
export * from "./chatUserState";
export * from "./chatConversationMeta";
export * from "./chatChannels";
