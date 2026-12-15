/**
 * Catalogue FR — compo de match (miroir de `lib/copy/app_copy_lineup.dart`).
 * Les libellés de poste et de formation vivent dans `lineupFormations.ts`.
 */
import { positionFullLabel, type LineupPosition } from "@/lib/lineup/lineupFormations";
import type { MatchLineupNotice } from "@/lib/lineup/matchLineupState";

/** Textes de la compo de match. */
export const lineupCopy = {
  /** Titre de l'écran de composition. */
  title: "Compo",
  /** Libellé court du bouton sur la fiche match. */
  actionShort: "Compos",
  /** Bouton d'ouverture de la bibliothèque d'équipe. */
  savedLineupsAction: "Compos enregistrées",
  /** Libellé accessible du bouton Enregistrer. */
  saveTooltip: "Enregistrer la compo",
  /** Sous-titre quand une compo enregistrée a été chargée. */
  basedOn: (name: string) => `Basée sur « ${name} »`,
  /** Compteur de cases remplies (`3/6`, `6/6 (+ libéro)`, `9/11`). */
  filledBadge: (filled: number, hasLibero: boolean, total = 6) => {
    const base = `${filled}/${total}`;
    return hasLibero ? `${base} (+ libéro)` : base;
  },

  /** Titre de la feuille de choix de formation. */
  formationSheetTitle: "Formation",
  /** Libellé accessible du bouton de formation (`Formation 4-3-3`). */
  formationSemantics: (label: string) => `Formation ${label}`,
  /**
   * Nombre de titulaires sous le libellé d'une formation (`8 titulaires`) ;
   * à n'afficher que s'il diffère de `lineupStandardStarters`.
   */
  formationStarters: (count: number) => `${count} titulaires`,
  /** Message après un changement de formation qui renvoie des joueurs au banc. */
  formationBenchedMessage: (count: number) =>
    count === 1 ? "1 joueur renvoyé sur le banc." : `${count} joueurs renvoyés sur le banc.`,
  /** Message après chargement avec cases vidées (0 = chargement sans perte). */
  emptiedMessage: (count: number) => {
    if (count === 0) return "Compo chargée.";
    if (count === 1) return "1 case laissée vide (joueur non convoqué).";
    return `${count} cases laissées vides (joueurs non convoqués).`;
  },
  /** Message d'une notice de l'état de l'écran (cases vidées ou renvoyés au banc). */
  noticeMessage: (notice: MatchLineupNotice) =>
    notice.kind === "emptied"
      ? lineupCopy.emptiedMessage(notice.count)
      : lineupCopy.formationBenchedMessage(notice.count),

  /** Libellé accessible d'un poste (`Buteur, vide` / `10, Demi d’ouverture : Nom`). */
  positionSpotSemantics: (position: LineupPosition, playerName: string | null) => {
    const name = positionFullLabel(position.role);
    const label = position.number === null ? name : `${position.number}, ${name}`;
    return playerName === null ? `${label}, vide` : `${label} : ${playerName}`;
  },
  /** Libellé accessible d'une case de zone (`Zone 4, vide` / `Zone 4 : Nom`). */
  zoneSpotSemantics: (zone: number, playerName: string | null) =>
    playerName === null ? `Zone ${zone}, vide` : `Zone ${zone} : ${playerName}`,
  /** Libellé de la case libéro. */
  liberoLabel: "Libéro",
  /** Libellé accessible de la case libéro. */
  liberoSpotSemantics: (playerName: string | null) =>
    playerName === null ? "Libéro, vide" : `Libéro : ${playerName}`,

  /** Titre du banc. */
  benchTitle: "Disponibles",
  /** Bouton du banc : remettre le titulaire sélectionné sur le banc. */
  benchSelectedAction: "Au banc",
  /** Bandeau quand un remplaçant est sélectionné. */
  placeHint: (playerName: string) => `Touche un poste pour placer ${playerName}`,
  /** Libellé accessible : annuler la sélection en cours. */
  cancelSelectionTooltip: "Annuler la sélection",
  /** Badge sur un absent (banc et terrain). */
  absentBadge: "Absent",
  /** Statut RSVP « présent ». */
  statusPresent: "Présent",
  /** Statut RSVP « peut-être ». */
  statusMaybe: "Peut-être",
  /** Statut RSVP « sans réponse ». */
  statusUnanswered: "Sans réponse",
  /** Statut hors convocation. */
  statusNotConvoked: "Non convoqué",
  /** Libellé accessible d'une tuile du banc (`Prénom Nom, statut`). */
  benchPlayerSemantics: (fullName: string, statusLabel: string) => `${fullName}, ${statusLabel}`,
  /** Banc vide (aucun convoqué). */
  benchEmpty: "Personne n’est convoqué pour ce match.",
  /** Aide sous l'état vide du banc. */
  benchEmptyHint: "Tu peux quand même soumettre une compo vide si besoin.",
  /** Banc vide parce que tous les convoqués sont placés. */
  benchAllPlaced: "Tout le monde est sur le terrain.",
  /** Pastille d'un membre inconnu (sorti / fiche absente). */
  unknownMemberInitial: "?",

  /** Bouton principal : première soumission de ma compo. */
  submitAction: "Soumettre ma compo",
  /** Bouton principal : compo déjà soumise, nouvelle version. */
  resubmitAction: "Mettre à jour ma compo",
  /** Confirmation après soumission. */
  submitSuccess: "Compo soumise, tes collègues la voient.",
  /** Échec de soumission. */
  submitFailed: "Impossible de soumettre la compo.",

  /** Libellé de mon onglet parmi ceux des coachs. */
  myTabLabel: "Toi",
  /** État d'un onglet de coach : proposition soumise. */
  tabSubmitted: "soumise",
  /** État d'un onglet de coach : rien de soumis. */
  tabNotSubmitted: "pas encore soumise",
  /** État de mon onglet : changements depuis ma dernière soumission. */
  tabModified: "modifiée depuis ta soumission",
  /** Libellé accessible d'un onglet de coach (`Julie, soumise`). */
  coachTabSemantics: (label: string, state: string) => `${label}, ${state}`,
  /** Onglet d'un collègue sans proposition. */
  notSubmittedTitle: "Pas encore soumise",
  /** Aide sous « Pas encore soumise ». */
  notSubmittedHint: (coachName: string) => `${coachName} n’a pas encore soumis sa compo pour ce match.`,
  /** Date de soumission sur l'onglet d'un collègue (« 12/10 à 13h45 »). */
  submittedOn: (dateTime: string) => `Soumise le ${dateTime}`,
  /** Bouton : reprendre la proposition d'un collègue dans mon onglet. */
  adoptAction: "Partir de cette compo",
  /** Titre de la confirmation avant d'écraser ma compo en cours. */
  adoptConfirmTitle: "Remplacer ta compo en cours ?",
  /** Corps de la confirmation. */
  adoptConfirmBody: "Tes changements pas encore soumis seront remplacés.",
  /** Bouton de confirmation du remplacement. */
  adoptConfirmAction: "Remplacer",

  /** Titre de la confirmation avant de quitter la page avec une compo non soumise. */
  leaveConfirmTitle: "Ta compo n’est pas soumise",
  /** Corps de la confirmation de sortie. */
  leaveConfirmBody: "Tes changements seront perdus si tu quittes la page sans soumettre ta compo.",
  /** Bouton : soumettre puis quitter la page. */
  leaveSubmitAction: "Soumettre et partir",
  /** Bouton : quitter sans soumettre. */
  leaveDiscardAction: "Partir sans enregistrer",
  /** Bouton : rester sur la page. */
  leaveStayAction: "Rester",

  /** Libellé accessible du bouton qui vide le terrain. */
  clearTooltip: "Effacer la compo",
  /** Titre de la confirmation avant de vider le terrain. */
  clearConfirmTitle: "Effacer ta compo ?",
  /** Corps de la confirmation. */
  clearConfirmBody:
    "Tous les joueurs retournent sur le banc. Ta compo déjà soumise reste visible des autres coachs tant que tu ne la mets pas à jour.",
  /** Bouton de confirmation. */
  clearConfirmAction: "Effacer",
  /** Bouton : effacer et ne plus afficher cette confirmation. */
  clearDontAskAction: "Effacer, ne plus demander",

  /** Titre de la feuille d'enregistrement. */
  saveSheetTitle: "Enregistrer la compo",
  /** Libellé du champ nom. */
  saveNameLabel: "Nom de la compo",
  /** Erreur si le nom est vide après trim. */
  saveNameEmpty: "Donne un nom à ta compo.",
  /** Erreur si le nom dépasse 40 caractères. */
  saveNameTooLong: "40 caractères max.",
  /** Bouton de confirmation d'enregistrement. */
  saveConfirm: "Enregistrer",
  /** Succès création. */
  saveCreated: "Compo enregistrée.",
  /** Succès mise à jour (même nameKey). */
  saveUpdated: "Compo mise à jour.",
  /** Échec d'enregistrement. */
  saveFailed: "Impossible d’enregistrer la compo.",

  /** Titre de la feuille des compos enregistrées. */
  savedSheetTitle: "Compos enregistrées",
  /** Liste vide de compos. */
  savedEmpty: "Aucune compo enregistrée pour cette équipe.",
  /** Aide sous l'état vide des compos. */
  savedEmptyHint: "Enregistre ta compo actuelle pour la retrouver plus tard.",
  /** Libellé accessible du bouton corbeille. */
  deleteTooltip: "Supprimer la compo",
  /** Confirmation avant suppression définitive. */
  deleteConfirm: (name: string) => `Supprimer « ${name} » ? C’est définitif.`,
  /** Annule la confirmation de suppression. */
  cancelDelete: "Annuler",
  /** Confirme la suppression. */
  confirmDelete: "Supprimer",
  /** Échec de suppression. */
  deleteFailed: "Impossible de supprimer la compo.",

  /** Libellé accessible de la croix de fermeture d'un dialog. */
  closeTooltip: "Fermer",
  /** Bouton d'annulation (dialogs de la compo). */
  cancelAction: "Annuler",
  /** Texte pendant le chargement des compos enregistrées. */
  savedLoading: "Chargement des compos…",
  /** Confirmation avant d'écraser une compo enregistrée de même nom. */
  saveOverwriteConfirm: (name: string) => `Une compo « ${name} » existe déjà. Tu veux l’écraser ?`,
  /** Bouton de confirmation d'écrasement. */
  saveOverwriteAction: "Écraser",

  /** Match illisible ou pas une seule équipe. */
  loadError: "Impossible de charger ce match.",
  /** Compo d'un match ouverte par quelqu'un qui n'entraîne pas l'équipe (portail). */
  accessDeniedTitle: "Compo réservée aux coachs",
  /** Aide sous l'accès refusé (portail). */
  accessDeniedHint: "Seuls les coachs de l’équipe préparent la compo de ce match.",
  /** Bouton de nouvel essai après un échec de chargement (portail). */
  retryAction: "Réessayer",
  /** Libellé accessible de la flèche retour vers le planning (portail). */
  backToPlanning: "Retour au planning",
  /** Alerte « n non dispo » (pluriel si n ≠ 1). */
  unavailableBadge: (count: number) => (count === 1 ? "1 non dispo" : `${count} non dispos`),
  /** Alerte « n non confirmés » (pluriel si n ≠ 1). */
  unconfirmedBadge: (count: number) => (count === 1 ? "1 non confirmé" : `${count} non confirmés`),
  /** Libellé accessible de la pile d'initiales (nom + alertes). */
  avatarsSemantics: (name: string, unavailable: number, unconfirmed: number) => {
    const parts = [
      ...(unavailable > 0 ? [lineupCopy.unavailableBadge(unavailable)] : []),
      ...(unconfirmed > 0 ? [lineupCopy.unconfirmedBadge(unconfirmed)] : []),
    ];
    return parts.length === 0 ? name : `${name} : ${parts.join(", ")}`;
  },
};
