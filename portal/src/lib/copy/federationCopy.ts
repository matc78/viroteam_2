import {
  FEDERATION_PROVIDERS,
  type FederationProviderId,
  type MatchOutcome,
} from "@/lib/standings/standingsTypes";

/** Libellé affiché d’un fournisseur (`FFVB`, `FFHandball`). */
function labelOf(provider: FederationProviderId): string {
  return FEDERATION_PROVIDERS[provider].label;
}

/**
 * Textes du lien fédéral d’une équipe (panneau Équipes du bureau). Mêmes
 * messages que `AppCopy.standings` côté app ; ceux qui nomment la fédération
 * prennent le fournisseur du club.
 */
export const federationCopy = {
  sectionTitle: (provider: FederationProviderId) =>
    `Calendrier ${labelOf(provider)}`,
  loading: (provider: FederationProviderId) =>
    `Chargement du lien ${labelOf(provider)}…`,
  loadFailed: (provider: FederationProviderId) =>
    `Impossible de lire le lien ${labelOf(provider)} de cette équipe.`,
  notLinked: (provider: FederationProviderId) =>
    `Pas liée à une poule ${labelOf(provider)}.`,
  linkAction: (provider: FederationProviderId) =>
    `Lier le calendrier ${labelOf(provider)}`,
  /** Parcours d'un adversaire hors volley : seulement ses matchs contre nous. */
  againstUsTitle: "Contre nous",
  againstUsEmpty: "Pas encore de match contre nous.",
  /** Rappel quand la phase est finie (plus de match à venir dans la poule). */
  newPhaseBadge: "Nouvelle phase ?",
  newPhaseHint:
    "Plus de match dans cette poule. Colle le lien de ta nouvelle poule.",
  newPhaseAction: "Nouvelle phase ? Lier la nouvelle poule",
  linkActionHint: "Matchs et classement importés tout seuls.",
  editLink: "Modifier",
  // ——— Dialog de liaison ———
  dialogEyebrow: (provider: FederationProviderId) =>
    `Calendrier ${labelOf(provider)}`,
  sheetTitle: (provider: FederationProviderId) =>
    `Calendrier et classement ${labelOf(provider)}`,
  sheetHelper: (provider: FederationProviderId) => {
    switch (provider) {
      case "ffhb":
        return "Colle le lien de la page de ta poule sur le site FFHandball (ffhandball.fr). On importe les matchs dans le planning et on suit le classement tout seuls.";
      case "ffr":
        return "Colle le lien de la page de ta poule sur Mon Club House (monclubhouse.ffr.fr). On importe les matchs dans le planning et on suit le classement tout seuls.";
      default:
        return "Colle le lien de la page calendrier de ta poule sur le site FFVB (ffvbbeach.org). On importe les matchs dans le planning et on suit le classement tout seuls.";
    }
  },
  exampleCaption:
    "C’est cette page-là : le calendrier de ta poule. Clique pour agrandir.",
  exampleImageLabel: (provider: FederationProviderId) =>
    `Exemple de page calendrier de poule ${labelOf(provider)}`,
  exampleClose: "Fermer l’exemple",
  urlLabel: "Lien de la poule",
  urlHint: (provider: FederationProviderId) => {
    switch (provider) {
      case "ffhb":
        return "https://www.ffhandball.fr/competitions/…";
      case "ffr":
        return "https://monclubhouse.ffr.fr/…";
      default:
        return "https://www.ffvbbeach.org/ffvbapp/resu/…";
    }
  },
  checkLink: "Vérifier le lien",
  checkingLink: "Vérification…",
  invalidLink: (provider: FederationProviderId) => {
    switch (provider) {
      case "ffhb":
        return "Ce lien ne ressemble pas à une page de poule FFHandball (ffhandball.fr/competitions/…/poule-…).";
      case "ffr":
        return "Ce lien ne ressemble pas à une page de poule FFR (monclubhouse.ffr.fr/…).";
      default:
        return "Ce lien ne ressemble pas à une page de poule FFVB (vbspo_calendrier.php).";
    }
  },
  /** Rappel : la fédé ne fournit pas encore les lieux (FFR). */
  venuesNotProvided: (provider: FederationProviderId) =>
    `Les lieux des matchs ne sont pas importés : on n’a pas encore l’accord de la ${labelOf(provider)} pour les récupérer. Ajoute-les toi-même depuis le planning.`,
  /** Indication courte sur un match sans lieu importé. */
  venueToFill: (provider: FederationProviderId) =>
    `Lieu à renseigner : la ${labelOf(provider)} ne le fournit pas encore.`,
  /** Ligne compacte des bonus offensifs / défensifs. */
  bonusLine: (offensive: number, defensive: number) =>
    `BO ${offensive} · BD ${defensive}`,
  linkCheckUnavailable:
    "Impossible de vérifier le lien pour l’instant, réessaie dans un moment.",
  pickTeam: "C’est laquelle, ton équipe ?",
  continueAction: "Continuer",
  back: "Retour",
  close: "Fermer",
  convocationStepTitle: "Qui est convoqué ?",
  convocationStepHelper: (provider: FederationProviderId) =>
    `Tout le monde est convoqué par défaut sur les matchs importés, et sur ceux que la ${labelOf(provider)} ajoutera en cours de saison. Décoche ceux qui ne jouent pas ce championnat.`,
  convocationStepLater:
    "Tu pourras ajuster match par match plus tard depuis le planning.",
  convocationLegend: "Convoqués par défaut",
  teamNoPlayers: "Aucun joueur dans cette équipe pour l’instant.",
  keepOnePlayerConvoked: "Garde au moins un joueur convoqué.",
  importAction: "Importer les matchs",
  importing: "Import en cours…",
  imported: (count: number) =>
    count <= 1
      ? `Calendrier lié, ${count} match importé.`
      : `Calendrier lié, ${count} matchs importés.`,
  teamInPool: (teamName: string) => `Équipe dans la poule : ${teamName}`,
  lastSync: (date: Date) =>
    `Synchro le ${date.toLocaleDateString("fr-FR", {
      day: "numeric",
      month: "long",
    })} à ${date.toLocaleTimeString("fr-FR", {
      hour: "2-digit",
      minute: "2-digit",
    })}`,
  syncFailed: "Dernière synchro ratée : on garde les données d’avant.",
  openOnSite: (provider: FederationProviderId) =>
    `Voir sur le site ${labelOf(provider)}`,
  refresh: "Actualiser",
  refreshing: (provider: FederationProviderId) =>
    `Synchro ${labelOf(provider)} en cours…`,
  refreshed: (changes: number) =>
    changes === 0
      ? "Déjà à jour."
      : `À jour : ${changes} match${changes > 1 ? "s" : ""} mis à jour.`,
  unlink: "Délier",
  unlinkTitle: (provider: FederationProviderId) =>
    `Délier le calendrier ${labelOf(provider)} ?`,
  unlinkBody:
    "Le classement disparaît et les matchs ne sont plus mis à jour.",
  deleteImportedMatches: "Supprimer aussi les matchs importés",
  deleteImportedMatchesHint:
    "Si le lien était le mauvais. Les matchs ajoutés à la main restent.",
  confirmUnlink: "Délier",
  cancel: "Annuler",
  unlinked: (provider: FederationProviderId) =>
    `Calendrier ${labelOf(provider)} délié.`,
  unlinkedWithMatches: (provider: FederationProviderId, count: number) =>
    count <= 1
      ? `Calendrier ${labelOf(provider)} délié, ${count} match supprimé.`
      : `Calendrier ${labelOf(provider)} délié, ${count} matchs supprimés.`,
  actionFailed: "Action impossible, réessaie.",
  /** Initiale d’une issue dans la forme récente (V, N, D). */
  outcomeLabel: (outcome: MatchOutcome) =>
    outcome === "win" ? "V" : outcome === "draw" ? "N" : "D",
} as const;
