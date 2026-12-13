import { ANNOUNCEMENT_BODY_MAX_CHARS } from "../types";

/**
 * Copy des push : tutoiement, voix vestiaire pour les joueurs (titres en
 * rotation), plus sobre pour le staff, neutre sur cotisation / annulation /
 * annonces. Parents : titres adoucis, sans insultes.
 */

/** Longueur cible d'un titre push (écran verrouillé iOS, police système). */
const PUSH_TITLE_MAX_CHARS = 26;

/** Tronque un texte pour le corps d'une push (ajoute « … » si besoin). */
export function truncatePushBody(
  text: string,
  maxChars = ANNOUNCEMENT_BODY_MAX_CHARS,
): string {
  const normalized = text.replace(/\s+/g, " ").trim();
  if (normalized.length <= maxChars) return normalized;
  return `${normalized.slice(0, Math.max(0, maxChars - 1)).trimEnd()}…`;
}

export type PushCopy = { title: string; body: string };

/** Tirage ∈ [0, 1) injectable pour les tests. */
export type CopyRandom = () => number;

/**
 * Contexte d'une push d'événement. Les heures sont déjà au format FR
 * (« 18h00 ») ; [dayLabel] au format « jeu. 23/10 ».
 */
export type EventPushContext = {
  /** Titre de l'event : nom d'équipe (entraînement, match) ou titre libre. */
  title: string;
  type: string;
  dayLabel: string;
  startTime?: string;
  meetingTime?: string;
  location?: string;
  /** Prénom de l'enfant quand la push s'adresse à un parent. */
  childFirstName?: string;
};

/** Options de tirage (tests). */
export type CopyPickOptions = {
  random?: CopyRandom;
};

/** Statut RSVP de la personne visée (soi ou l'enfant). */
export type RsvpStatus = "yes" | "maybe" | "no" | "none";

/** Tirage uniforme dans [items] ; [random] injectable (∈ [0, 1)). */
export function pickRandom<T>(
  items: readonly T[],
  random: CopyRandom = Math.random,
): T {
  if (items.length === 0) {
    throw new Error("pickRandom: liste vide");
  }
  const index = Math.min(
    items.length - 1,
    Math.max(0, Math.floor(random() * items.length)),
  );
  return items[index]!;
}

/** Libellé FR d’un statut RSVP Firestore. */
export function rsvpStatusLabel(status: string): string {
  switch (String(status ?? "").trim()) {
    case "yes":
      return "Oui";
    case "maybe":
      return "Peut-être";
    case "no":
      return "Non";
    default:
      return "Sans réponse";
  }
}

/** Normalise un statut RSVP Firestore (inconnu = sans réponse). */
export function normalizeRsvpStatus(status: unknown): RsvpStatus {
  const value = String(status ?? "").trim();
  if (value === "yes" || value === "maybe" || value === "no") return value;
  return "none";
}

/** Libellé FR du type d’événement (« Entraînement », « Match »…). */
export function eventTypePushLabel(type: string): string {
  switch (normalizeEventType(type)) {
    case "training":
      return "Entraînement";
    case "match":
      return "Match";
    case "tournament":
      return "Tournoi";
    case "meeting":
      return "Réunion";
    default:
      return "Événement";
  }
}

/** Type d'event canonique (`training`, `match`, `tournament`, `meeting`, `other`). */
export function normalizeEventType(type: string): string {
  switch (String(type ?? "").trim().toLowerCase()) {
    case "training":
    case "entraînement":
    case "entrainement":
      return "training";
    case "match":
      return "match";
    case "tournament":
    case "tournoi":
      return "tournament";
    case "meeting":
    case "réunion":
    case "reunion":
      return "meeting";
    default:
      return "other";
  }
}

/** Type d'event précédé de son article (« l'entraînement », « la réunion »…). */
export function eventTypeWithArticle(type: string): string {
  switch (normalizeEventType(type)) {
    case "training":
      return "l’entraînement";
    case "match":
      return "le match";
    case "tournament":
      return "le tournoi";
    case "meeting":
      return "la réunion";
    default:
      return "l’événement";
  }
}

/** Pluriel du type pour le récap (« 2 entraînements »). */
export function eventTypeCountLabel(type: string, count: number): string {
  const plural = count > 1;
  switch (normalizeEventType(type)) {
    case "training":
      return `${count} entraînement${plural ? "s" : ""}`;
    case "match":
      return `${count} match${plural ? "s" : ""}`;
    case "tournament":
      return `${count} tournoi${plural ? "s" : ""}`;
    case "meeting":
      return `${count} réunion${plural ? "s" : ""}`;
    default:
      return `${count} événement${plural ? "s" : ""}`;
  }
}

export function capitalize(text: string): string {
  return text.charAt(0).toUpperCase() + text.slice(1);
}

export function joinParts(parts: Array<string | undefined>): string {
  return parts.map((part) => part?.trim() ?? "").filter(Boolean).join(" · ");
}

export function rng(options?: CopyPickOptions): CopyRandom {
  return options?.random ?? Math.random;
}

/** « Entraînement jeu. 23/10 ». */
export function typeDay(ctx: EventPushContext): string {
  return `${eventTypePushLabel(ctx.type)} ${ctx.dayLabel}`;
}

/** « Entraînement jeu. 23/10 à 18h00 ». */
export function typeDayTime(ctx: EventPushContext): string {
  const time = ctx.startTime ? ` à ${ctx.startTime}` : "";
  return `${typeDay(ctx)}${time}`;
}

/**
 * Titre court pour les rappels / confirmations : type + jour, ou
 * « {enfant} · {type} » pour un parent (jour et équipe dans le corps).
 */
export function eventHeadline(ctx: EventPushContext): string {
  const child = ctx.childFirstName?.trim();
  if (child) return fitPushTitle(`${child} · ${eventTypePushLabel(ctx.type)}`);
  return fitPushTitle(typeDay(ctx));
}

/** Titre de l'event s'il apporte une info (pas une simple répétition du type). */
export function eventSubject(ctx: EventPushContext): string {
  const title = ctx.title.trim();
  if (!title) return "";
  if (title.toLowerCase() === eventTypePushLabel(ctx.type).toLowerCase()) return "";
  return title;
}

/**
 * Garde un titre sous [PUSH_TITLE_MAX_CHARS] ; sinon [fallback] ou troncature
 * avec ellipse en dernier recours.
 */
export function fitPushTitle(text: string, fallback?: string): string {
  const normalized = text.replace(/\s+/g, " ").trim();
  if (normalized.length <= PUSH_TITLE_MAX_CHARS) return normalized;
  const safeFallback = fallback?.replace(/\s+/g, " ").trim();
  if (safeFallback && safeFallback.length <= PUSH_TITLE_MAX_CHARS) return safeFallback;
  return `${normalized.slice(0, Math.max(0, PUSH_TITLE_MAX_CHARS - 1)).trimEnd()}…`;
}

/** Équipe / titre libre + heure (+ lieu si demandé) pour le corps. */
export function eventContextLine(
  ctx: EventPushContext,
  options: { includeLocation?: boolean } = {},
): string {
  return joinParts([
    eventSubject(ctx),
    ctx.startTime,
    options.includeLocation ? ctx.location : undefined,
  ]);
}

/** « Tu viens ? » ou « Léo vient ? » selon le destinataire. */
export function comingQuestion(ctx: EventPushContext): string {
  const child = ctx.childFirstName?.trim();
  return child ? `${child} vient ?` : "Tu viens ?";
}
