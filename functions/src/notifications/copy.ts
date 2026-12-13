/**
 * Copy des push : tutoiement, voix vestiaire pour les joueurs (titres en
 * rotation), plus sobre pour le staff, neutre sur cotisation / annulation /
 * annonces. Parents : titres adoucis, sans insultes.
 *
 * Point d'entrée : réexports des modules par type de notification (dossier
 * ./copy/) — ne pas casser les imports `from "./copy"` des modules voisins.
 */

export * from "./copy/core";
export * from "./copy/reminders";
export * from "./copy/lifecycle";
export * from "./copy/rsvp";
export * from "./copy/misc";
