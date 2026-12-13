/**
 * Service cotisations (portail admin).
 *
 * Découpé par domaine métier ; ce fichier reste le point d'entrée public :
 * toutes les fonctions et types historiques sont réexportés à l'identique.
 *
 * - `feeTypes` : types, parsing des documents et constantes de statuts.
 * - `feeRefs` : références de collections Firestore et uid courant.
 * - `feeLedger` : historique des transactions (payment_events).
 * - `feeComputations` : montants, statuts et échéances (calculs purs).
 * - `feeSeasons` : CRUD des saisons de cotisations.
 * - `feePayments` : fiches membres et encaissements (hors-ligne, ajustement, bulk).
 * - `feeStatusMutations` : statuts, aides et application en lot.
 */
export * from "./feeTypes";
export * from "./feeRefs";
export * from "./feeLedger";
export * from "./feeComputations";
export * from "./feeSeasons";
export * from "./feePayments";
export * from "./feeStatusMutations";
