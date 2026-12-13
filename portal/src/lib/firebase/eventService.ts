/**
 * Service événements (portail admin).
 *
 * Découpé par domaine métier ; ce fichier reste le point d'entrée public :
 * toutes les fonctions et types historiques sont réexportés à l'identique.
 *
 * - `eventTypes` : types, constantes et helpers de date purs.
 * - `eventParsing` : parsing des documents Firestore `events` en vues portail.
 * - `eventCalendarFormat` : libellés et grilles calendrier (fr-FR).
 * - `eventTeams` : chargement des équipes et des membres pour le planning.
 * - `eventQueries` : requêtes et chargements d'événements (à venir, parent, planning).
 * - `eventMutations` : création / édition / annulation / suppression.
 * - `eventAudience` : convocations (audience) et synchronisation rosters.
 */
export * from "./eventTypes";
export * from "./eventParsing";
export * from "./eventCalendarFormat";
export * from "./eventTeams";
export * from "./eventQueries";
export * from "./eventMutations";
export * from "./eventAudience";
