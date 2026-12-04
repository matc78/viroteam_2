import type { StatusTone } from "@/components/ui/StatusBadge";

/**
 * Vocabulaire unique du statut d'inscription d'une fiche (compte lié ou non),
 * partagé par la table Membres, l'onglet Activation et le détail membre.
 */
export const registrationCopy = {
  linked: "Inscrit",
  notLinked: "Pas encore inscrit",
  toInvite: "À inviter",
  inviteSent: "Invitation envoyée",
  noEmail: "Sans e-mail",
} as const;

/** Statut d'inscription affiché en badge. */
export type RegistrationStatus = keyof typeof registrationCopy;

/** Ton du badge de chaque statut d'inscription (même couleur partout). */
export const registrationTone: Record<RegistrationStatus, StatusTone> = {
  linked: "success",
  notLinked: "warning",
  toInvite: "warning",
  inviteSent: "info",
  noEmail: "neutral",
};
