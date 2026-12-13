/**
 * Service membres (portail admin).
 *
 * Découpé par domaine métier ; ce fichier reste le point d'entrée public :
 * toutes les fonctions et types historiques sont réexportés à l'identique.
 *
 * - `memberTypes` : types, constantes et helpers de tri / validité d’invitation.
 * - `memberCollections` : références de collections Firestore (members, invitations, club).
 * - `memberParsing` : parsing des documents Firestore `members` en vues portail.
 * - `memberQueries` : chargements et enrichissement des fiches membres.
 * - `memberInvites` : codes d’invitation, ajout de membre et gestion des invitations.
 * - `memberMutations` : droits, suppression, licence et profil des membres en attente.
 */
export * from "./memberTypes";
export * from "./memberCollections";
export * from "./memberParsing";
export * from "./memberQueries";
export * from "./memberInvites";
export * from "./memberMutations";
