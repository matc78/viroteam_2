/**
 * Service accueil (portail admin).
 *
 * Découpé par domaine métier ; ce fichier reste le point d'entrée public :
 * toutes les fonctions et types historiques sont réexportés à l'identique.
 *
 * - `homeTypes` : types des dashboards (admin, coach, joueur) et segments KPI.
 * - `homeComputations` : calculs purs (KPIs cotisations, encaissements, alertes bureau).
 * - `homeEventScope` : fenêtre « semaine qui arrive » et events perso (coach / joueur).
 * - `homeAdmin` : agrégation de la home dashboard bureau.
 * - `homeCoach` : agrégation de la home coach (scope équipes).
 * - `homePlayer` : agrégation de la home joueur.
 */
export * from "./homeTypes";
export * from "./homeComputations";
export * from "./homeEventScope";
export * from "./homeAdmin";
export * from "./homeCoach";
export * from "./homePlayer";
