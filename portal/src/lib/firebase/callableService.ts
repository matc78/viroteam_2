import { FirebaseError } from "firebase/app";
import { getFunctions, httpsCallable } from "firebase/functions";
import { getFirebaseApp, getFirebaseAuth, getFirestoreDatabaseId } from "./app";
import {
  isFirestorePermissionDenied,
  shouldWriteOwnRsvpDirectly,
  updateOwnEventRsvp,
} from "./eventRsvpWrite";

const FUNCTIONS_REGION = "europe-west1";

function functionsClient() {
  return getFunctions(getFirebaseApp(), FUNCTIONS_REGION);
}

/**
 * Nom de callable selon la base Firestore du portail.
 * `v2-prod` → `name` ; sinon → `nameDev`.
 */
function cloudCallableName(name: string): string {
  return getFirestoreDatabaseId() === "v2-prod" ? name : `${name}Dev`;
}

/** `details.reason` des Functions quand l’e-mail du compte n’est pas confirmé. */
export const EMAIL_NOT_VERIFIED_REASON = "email_not_verified";

/** Erreur de callable avec la raison métier éventuelle (`details.reason`). */
export class CallableError extends Error {
  constructor(
    message: string,
    readonly reason: string | null,
    /** Code Functions sans préfixe (`internal`, `resource-exhausted`…). */
    readonly code: string | null = null,
  ) {
    super(message);
    this.name = "CallableError";
  }
}

/** Vrai si la callable a refusé l’action faute d’e-mail confirmé. */
export function isEmailNotVerifiedError(error: unknown): boolean {
  return error instanceof CallableError && error.reason === EMAIL_NOT_VERIFIED_REASON;
}

function unwrapCallableError(error: unknown): Error {
  if (error instanceof FirebaseError) {
    const message = error.message
      .replace(/^Firebase:\s*/i, "")
      .replace(/\s*\([^)]*\)\.?$/, "")
      .trim();
    const details = (error as FirebaseError & { details?: unknown }).details;
    const reason =
      details && typeof details === "object" && "reason" in details
        ? String((details as { reason?: unknown }).reason ?? "") || null
        : null;
    return new CallableError(
      message || "Action impossible.",
      reason,
      error.code.replace(/^functions\//, ""),
    );
  }
  if (error instanceof Error) return error;
  return new Error("Action impossible.");
}

/** Codes dont le message n’est pas lisible par un utilisateur. */
const TECHNICAL_CALLABLE_CODES = new Set([
  "unknown",
  "internal",
  "unavailable",
  "deadline-exceeded",
  "resource-exhausted",
  "cancelled",
]);

/**
 * Message à afficher pour une erreur de callable : le message métier (en
 * français, écrit par les Functions), sinon [fallback] pour les erreurs
 * techniques (codes réseau / serveur, libellés bruts). [byCode] remplace
 * le repli pour un code donné (ex. `resource-exhausted` → « trop tôt »).
 * Aligné sur `callableErrorMessage` de l’app.
 */
export function callableErrorMessage(
  error: unknown,
  fallback: string,
  byCode: Partial<Record<string, string>> = {},
): string {
  if (error instanceof CallableError && error.code) {
    const specific = byCode[error.code];
    if (specific) return specific;
    if (TECHNICAL_CALLABLE_CODES.has(error.code)) return fallback;
  }
  const message = error instanceof Error ? error.message.trim() : "";
  // Libellés bruts (`NOT FOUND`, `internal`) : pas un message utilisateur.
  if (!message || /^[A-Z _]+$/.test(message) || /^[a-z-]+$/.test(message)) {
    return fallback;
  }
  return message;
}

async function callFunction<TReq, TRes>(
  name: string,
  payload: TReq,
  options: { timeoutMs?: number } = {},
): Promise<TRes> {
  try {
    const callable = httpsCallable<TReq, TRes>(
      functionsClient(),
      cloudCallableName(name),
      options.timeoutMs ? { timeout: options.timeoutMs } : undefined,
    );
    const result = await callable(payload);
    return result.data;
  } catch (error) {
    throw unwrapCallableError(error);
  }
}

/**
 * Remplace les droits d’un membre (droit Administrateur du club exigé).
 * Le serveur valide et normalise la liste, garde le dernier admin et met à
 * jour l’index `club.adminIds`. Retourne les droits enregistrés.
 */
export async function setMemberPermissions(params: {
  clubId: string;
  memberId: string;
  permissions: string[];
}): Promise<{ ok: boolean; permissions: string[] }> {
  return callFunction("setMemberPermissions", params);
}

/** Brouillon de club envoyé à `createClub` (validé côté serveur). */
export type CreateClubPayload = {
  name: string;
  sport: string;
  city: string;
  postalCode: string;
  address: string;
  description: string;
  brandColorHex: string;
  practiceLocations: Record<string, string>[];
  seasonEndDateMs: number;
};

/**
 * Crée un club ; le fondateur y reçoit le droit Administrateur (les droits
 * ne s’écrivent que côté serveur).
 */
export async function createClub(
  params: CreateClubPayload,
): Promise<{ ok: boolean; clubId: string }> {
  return callFunction("createClub", params);
}

/**
 * Retire un membre du club (admin du club uniquement).
 * Le serveur nettoie `adminIds`, `memberCount`, les équipes,
 * l’invitation pending et `users/{uid}.memberClubIds`.
 */
export async function removeMember(params: {
  clubId: string;
  memberId: string;
}): Promise<{ ok: boolean }> {
  return callFunction("removeMember", params);
}

/** Invitation trouvée par `lookupInvitationByCode` (jamais l’e-mail complet). */
export type LookupInvitationPayload = {
  clubId: string;
  invitationId: string;
  code: string;
  type: "member" | "guardian" | "team";
  status: "pending";
  firstName: string;
  lastName: string;
  /** E-mail masqué, ex. « m•••@gmail.com ». */
  emailHint: string | null;
  clubName: string;
  clubSport: string;
  memberId: string | null;
  /** ISO 8601 ou null. */
  expiresAt: string | null;
  teamId: string | null;
  teamName: string | null;
  useCount: number | null;
  maxUses: number | null;
};

export type LookupInvitationResult =
  | { found: false; reason?: "expired" | "exhausted" }
  | { found: true; invitation: LookupInvitationPayload };

/**
 * Recherche une invitation pending par code (sans authentification).
 * Remplace la requête collection group côté client, interdite par les règles.
 */
export async function lookupInvitationByCode(params: {
  code: string;
}): Promise<LookupInvitationResult> {
  return callFunction("lookupInvitationByCode", params);
}

/**
 * Anonymise les fiches membre puis supprime le compte Auth de l’appelant.
 * Le client doit se réauthentifier avant, puis `signOut` après.
 */
export async function deleteMyAccount(): Promise<{
  ok: boolean;
  anonymizedMembers: number;
}> {
  return callFunction("deleteMyAccount", {});
}

/** Résultat d’un envoi d’invitation membre via Brevo. */
export type SendMemberInvitesResult = {
  ok: true;
  sent: number;
  skipped: number;
  failed: number;
  results: Array<{
    memberId: string;
    status: "sent" | "skipped" | "failed";
    reason?: string;
    messageId?: string;
  }>;
};

/**
 * Envoie les e-mails d’invitation membre via Brevo (admin club).
 * Chaque destinataire reçoit son code pending individuel.
 */
export async function sendMemberInvites(params: {
  clubId: string;
  memberIds: string[];
}): Promise<SendMemberInvitesResult> {
  return callFunction("sendMemberInvites", params);
}

/** Invite un parent sur une fiche joueur (admin ou titulaire). */
export async function inviteGuardian(params: {
  clubId: string;
  memberId: string;
  email: string;
}): Promise<{
  ok: boolean;
  invitationId: string;
  code: string;
  expiresAt: string;
  accountExists: boolean;
}> {
  return callFunction("inviteGuardian", params);
}

/** Active le lien parent pour l’adulte connecté. */
export async function linkGuardian(params?: {
  clubId?: string;
  invitationId?: string;
}): Promise<{ ok: boolean; clubId: string; memberId: string }> {
  return callFunction("linkGuardian", params ?? {});
}

/**
 * Accepte une invitation membre (joueur / coach / admin) pour le compte connecté.
 * Réservée à l’e-mail invité — utiliser `linkGuardian` pour une invitation parent.
 */
export async function acceptInvitation(params: {
  clubId: string;
  invitationId: string;
}): Promise<{ ok: true; memberId: string }> {
  return callFunction("acceptInvitation", params);
}

/** Résultat create/refresh du code d’équipe multi-usage. */
export type TeamInviteResult = {
  ok: true;
  clubId: string;
  teamId: string;
  invitationId: string;
  code: string;
  expiresAt: string;
  useCount: number;
  maxUses: number;
  joinUrl: string;
  teamName: string;
};

/**
 * Crée ou renvoie le code d’équipe (`forceRefresh` régénère).
 */
export async function createOrRefreshTeamInvite(params: {
  clubId: string;
  teamId: string;
  forceRefresh?: boolean;
}): Promise<TeamInviteResult> {
  return callFunction("createOrRefreshTeamInvite", params);
}

/** Révoque (expire) le code d’équipe actif. */
export async function revokeTeamInvite(params: {
  clubId: string;
  invitationId: string;
}): Promise<{ ok: true }> {
  return callFunction("revokeTeamInvite", params);
}

/**
 * Accepte un code d’équipe multi-usage (claim/create + roster immédiat).
 */
export async function acceptTeamInvitation(params: {
  clubId: string;
  invitationId: string;
}): Promise<{ ok: true; memberId: string; alreadyInTeam: boolean }> {
  return callFunction("acceptTeamInvitation", params);
}

/** Révoque le lien parent (admin ou titulaire). */
export async function revokeGuardian(params: {
  clubId: string;
  memberId: string;
  parentUid?: string;
}): Promise<{ ok: boolean }> {
  return callFunction("revokeGuardian", params);
}

/** Change l’e-mail d’une invitation parent pending. */
export async function updateGuardianInviteEmail(params: {
  clubId: string;
  memberId: string;
  email: string;
  invitationId?: string;
}): Promise<{ ok: boolean; invitationId: string; email: string }> {
  return callFunction("updateGuardianInviteEmail", params);
}

/** Prolonge l’expiration d’une invitation parent pending. */
export async function extendGuardianInvite(params: {
  clubId: string;
  memberId: string;
  invitationId?: string;
}): Promise<{
  ok: boolean;
  invitationId: string;
  code: string;
  expiresAt: string;
}> {
  return callFunction("extendGuardianInvite", params);
}

/** Régénère le code d’une invitation parent pending. */
export async function regenerateGuardianInvite(params: {
  clubId: string;
  memberId: string;
  invitationId?: string;
}): Promise<{
  ok: boolean;
  invitationId: string;
  code: string;
  expiresAt: string;
}> {
  return callFunction("regenerateGuardianInvite", params);
}

/**
 * RSVP pour soi, un enfant lié, ou (staff) un autre membre.
 * Pour soi : écriture Firestore directe (comme l’app) ; si les rules
 * `isEventAudience` refusent (admin hors audience, etc.), repli sur la
 * callable — plus permissive pour « agir pour sa fiche ».
 * Parent / staff pour un autre : callable uniquement.
 */
export async function setEventRsvp(params: {
  clubId: string;
  eventId: string;
  memberId: string;
  value: "yes" | "maybe" | "no";
}): Promise<{ ok: boolean }> {
  const uid = getFirebaseAuth().currentUser?.uid ?? null;
  if (shouldWriteOwnRsvpDirectly(uid, params.memberId)) {
    try {
      await updateOwnEventRsvp(params);
      return { ok: true };
    } catch (error) {
      if (!isFirestorePermissionDenied(error)) throw error;
    }
  }
  return callFunction("setEventRsvp", params);
}

/** Checkout HelloAsso pour sa fiche ou un enfant lié (dormant). */
export async function createHelloAssoCheckout(params: {
  clubId: string;
  seasonId: string;
  memberId: string;
  amountCents: number;
  installmentCount?: number;
  returnUrl: string;
  backUrl?: string;
  errorUrl?: string;
}): Promise<{ redirectUrl?: string; checkoutUrl?: string }> {
  return callFunction("createHelloAssoCheckout", params);
}

/** Crée / reprend l'onboarding Stripe Connect Express (admin). */
export async function createStripeConnectLink(params: {
  clubId: string;
  returnUrl: string;
  refreshUrl: string;
}): Promise<{
  ok: boolean;
  url: string;
  accountId: string;
  status: string;
}> {
  return callFunction("createStripeConnectLink", params);
}

/** Rafraîchit le statut Connect Stripe du club (admin). */
export async function getStripeConnectStatus(params: {
  clubId: string;
}): Promise<{
  ok: boolean;
  status: string;
  accountId: string | null;
  chargesEnabled: boolean;
  detailsSubmitted: boolean;
}> {
  return callFunction("getStripeConnectStatus", params);
}

/** Checkout Stripe (PaymentIntent) pour sa fiche ou un enfant lié. */
export async function createStripeCheckout(params: {
  clubId: string;
  seasonId: string;
  memberId: string;
  amountCents: number;
  currency?: string;
  aids?: Array<{
    type: string;
    amountCents: number;
    promoCode?: string;
    label?: string;
  }>;
}): Promise<{
  ok: boolean;
  sessionId?: string;
  paymentIntentId?: string | null;
  clientSecret?: string | null;
  publishableKey?: string | null;
  message?: string;
}> {
  return callFunction("createStripeCheckout", params);
}

/** Enregistre un token FCM (app ou web). */
export async function registerFcmToken(params: {
  token: string;
  platform: "ios" | "android" | "web";
}): Promise<{ ok: boolean }> {
  return callFunction("registerFcmToken", params);
}

/** Supprime un token FCM. */
export async function unregisterFcmToken(params: {
  token: string;
}): Promise<{ ok: boolean }> {
  return callFunction("unregisterFcmToken", params);
}

/** Envoi manuel d'une notif event (coach / admin). */
export async function sendEventPush(params: {
  clubId: string;
  eventId: string;
}): Promise<{ ok: boolean; recipientCount: number; tokenCount: number }> {
  return callFunction("sendEventPush", params);
}

/** Portée d’une modification de convoqués (`following` : série récurrente). */
export type EventConvocationScope = "occurrence" | "following";

/**
 * Retire / réintègre des joueurs des convoqués d’un événement (coach / admin).
 * `excludeIds` / `reintegrateIds` sont des deltas par rapport à l’état actuel ;
 * `following` applique aussi aux occurrences suivantes de la série (jamais
 * aux séances passées). Le serveur gère `teamMemberIds`, `excludedMemberIds`,
 * le nettoyage RSVP et la notif « Nouvelle convocation » des réintégrés.
 */
export async function updateEventConvocations(params: {
  clubId: string;
  eventId: string;
  excludeIds: string[];
  reintegrateIds: string[];
  scope: EventConvocationScope;
}): Promise<{ ok: true; updatedCount: number }> {
  return callFunction("updateEventConvocations", params);
}

/**
 * Upload le logo club (callable Admin SDK).
 * Contourne la limite Storage rules ↔ bases Firestore nommées.
 */
export async function uploadClubLogo(params: {
  clubId: string;
  imageBase64: string;
  contentType?: string;
}): Promise<{ logoUrl: string }> {
  return callFunction("uploadClubLogo", params);
}

/** Démarre une DM avec coaches / admins (joueur ou parent). */
export async function createCoachDm(params: {
  clubId: string;
  targetUids: string[];
  teamId?: string;
}): Promise<{ conversationId: string }> {
  return callFunction("createCoachDm", params);
}

/** Crée un canal admin ciblé (catégories / équipes / parents). */
export async function createCategoryChannel(params: {
  clubId: string;
  title: string;
  scopeType: "categories" | "teams" | "parents";
  scopeIds: string[];
  /** @deprecated Préférer scopeType + scopeIds. */
  categoryKey?: string;
  writePolicy?: string;
}): Promise<{ conversationId: string }> {
  return callFunction("createCategoryChannel", params);
}

/** Backfill conversations système d’un club. */
export async function ensureClubChatSynced(params: {
  clubId: string;
}): Promise<{ teamsSynced: number }> {
  return callFunction("ensureClubChatSynced", params);
}

/**
 * Attente côté client d’un import / d’une synchro FFVB : au-delà des 120 s
 * de la callable, pour ne pas annoncer un échec pendant que le serveur finit.
 */
const FEDERATION_SYNC_TIMEOUT_MS = 150_000;

/** Bilan d’une synchro FFVB (matchs du planning créés / modifiés). */
export type TeamFederationSyncReport = {
  created: number;
  updated: number;
  unchanged: number;
  missing: number;
};

/**
 * Actualise maintenant le calendrier FFVB d’une équipe (gestionnaire
 * d’équipes ou coach de l’équipe). Une fois toutes les 10 minutes par équipe.
 */
export async function refreshTeamFederation(params: {
  clubId: string;
  teamId: string;
}): Promise<TeamFederationSyncReport> {
  return callFunction("refreshTeamFederation", params, {
    timeoutMs: FEDERATION_SYNC_TIMEOUT_MS,
  });
}

/** Poule FFVB vérifiée par `previewFederationLink` (rien n’est écrit). */
export type FederationLinkPreview = {
  poolLabel: string;
  /** Équipes de la poule, par rang si le classement existe. */
  teams: { key: string; name: string }[];
};

/** Vérifie un lien de poule FFVB et liste ses équipes. */
export async function previewFederationLink(params: {
  clubId: string;
  teamId: string;
  url: string;
}): Promise<FederationLinkPreview> {
  return callFunction("previewFederationLink", params);
}

/**
 * Lie l’équipe à sa poule FFVB et importe la saison sans notifier.
 * `excludedMemberIds` : joueurs non convoqués par défaut sur les matchs
 * importés et sur ceux ajoutés par les synchros suivantes.
 */
export async function linkTeamFederation(params: {
  clubId: string;
  teamId: string;
  url: string;
  teamKey: string;
  excludedMemberIds: string[];
}): Promise<TeamFederationSyncReport> {
  return callFunction("linkTeamFederation", params, {
    timeoutMs: FEDERATION_SYNC_TIMEOUT_MS,
  });
}

/**
 * Délie l’équipe de sa poule FFVB : supprime le lien et le classement.
 * `deleteImportedMatches` retire aussi les matchs importés (lien erroné).
 */
export async function unlinkTeamFederation(params: {
  clubId: string;
  teamId: string;
  deleteImportedMatches: boolean;
}): Promise<{ ok: boolean; deletedMatches: number }> {
  return callFunction("unlinkTeamFederation", params);
}

/**
 * Annule ou supprime une série récurrente en une fois (une seule push récap
 * côté serveur). Retourne le nombre d’occurrences touchées.
 */
export async function applyEventSeriesLifecycle(params: {
  clubId: string;
  seriesId: string;
  action: "cancel" | "delete";
  title?: string;
}): Promise<{ count: number }> {
  return callFunction("applyEventSeriesLifecycle", params);
}

/** Acquitte une notice planning FFVB. */
export async function acknowledgePlanningNoticeCallable(params: {
  clubId: string;
  noticeId: string;
}): Promise<{ ok: boolean }> {
  return callFunction("acknowledgePlanningNotice", params);
}

/** Rétablit un match FFVB annulé (et applique le patch en attente). */
export async function restoreFederationEventCallable(params: {
  clubId: string;
  eventId: string;
  noticeId?: string;
}): Promise<{ ok: boolean }> {
  return callFunction("restoreFederationEvent", params);
}
