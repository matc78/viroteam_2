import type {
  CopyPickOptions,
  CopyRandom,
  EventPushContext,
  PushCopy,
} from "./core";
import {
  eventHeadline,
  eventSubject,
  eventTypePushLabel,
  fitPushTitle,
  joinParts,
  normalizeRsvpStatus,
  pickRandom,
  rng,
  rsvpStatusLabel,
  truncatePushBody,
  typeDay,
} from "./core";

/** Corps digest coéquipiers multi. */
export const TEAMMATE_DIGEST_BODIES = [
  "Jette un œil",
  "Check le planning",
] as const;

/**
 * Nom court pour une push RSVP : « Prénom N. ».
 * Fallback sur displayName (même format) puis « Un membre ».
 */
export function formatMemberShortName(params: {
  firstName?: string | null;
  lastName?: string | null;
  displayName?: string | null;
}): string {
  const firstName = String(params.firstName ?? "").trim();
  const lastName = String(params.lastName ?? "").trim();
  if (firstName && lastName) {
    return `${firstName} ${lastName.charAt(0).toUpperCase()}.`;
  }
  if (firstName) return firstName;

  const displayName = String(params.displayName ?? "").trim();
  if (!displayName) return "Un membre";
  const parts = displayName.split(/\s+/).filter(Boolean);
  if (parts.length >= 2) {
    // Prénom = 1er token ; nom = le reste → initiale du début du nom (« DEL… » → D.).
    const lastNameStart = parts[1]!;
    return `${parts[0]} ${lastNameStart.charAt(0).toUpperCase()}.`;
  }
  return displayName;
}

/** Une réponse RSVP dans un digest push. */
export type RsvpDigestEntry = {
  memberName: string;
  status: string;
  /** Statut avant le changement ; utile pour signaler un retournement. */
  previousStatus?: string;
};

/** Décompte des réponses d'un event (convoqués). */
export type RsvpTally = { yes: number; no: number; maybe: number; none: number };

/** « 12 oui, 3 non, 1 peut-être, 4 sans réponse » (zéros omis sauf oui / non). */
export function formatRsvpTally(tally: RsvpTally): string {
  const parts = [`${tally.yes} oui`, `${tally.no} non`];
  if (tally.maybe > 0) parts.push(`${tally.maybe} peut-être`);
  if (tally.none > 0) parts.push(`${tally.none} sans réponse`);
  return parts.join(", ");
}

/** True si le joueur était présent et bascule en absent / peut-être. */
export function isRsvpPresenceFlip(previousStatus: string | undefined, status: string): boolean {
  return (
    normalizeRsvpStatus(previousStatus) === "yes" &&
    (normalizeRsvpStatus(status) === "no" ||
      normalizeRsvpStatus(status) === "maybe")
  );
}

/**
 * True si passage vers une présence (oui) depuis un statut connu non-oui.
 * Sans [previousStatus], on reste sur la phrase simple « X vient ».
 */
export function isRsvpJoin(
  previousStatus: string | undefined,
  status: string,
): boolean {
  if (previousStatus == null || String(previousStatus).trim() === "") {
    return false;
  }
  return (
    normalizeRsvpStatus(status) === "yes" &&
    normalizeRsvpStatus(previousStatus) !== "yes"
  );
}

/** « Marie D. vient », « Paul G. ne vient pas »… */
function rsvpSentence(name: string, status: string): string {
  switch (normalizeRsvpStatus(status)) {
    case "yes":
      return `${name} vient`;
    case "no":
      return `${name} ne vient pas`;
    case "maybe":
      return `${name} : peut-être`;
    default:
      return `${name} a retiré sa réponse`;
  }
}

/** Variantes titre RSVP staff (une réponse). */
function rsvpStaffTitle(
  name: string,
  status: string,
  previousStatus: string | undefined,
  random: CopyRandom,
): string {
  const normalized = normalizeRsvpStatus(status);
  if (isRsvpPresenceFlip(previousStatus, status)) {
    return pickRandom(
      [`${name} a basculé`, `${name} se désiste`, rsvpSentence(name, status)],
      random,
    );
  }
  if (isRsvpJoin(previousStatus, status)) {
    return pickRandom(
      [`${name} s’ajoute`, rsvpSentence(name, status)],
      random,
    );
  }
  if (
    previousStatus != null &&
    String(previousStatus).trim() !== "" &&
    normalized === "no" &&
    normalizeRsvpStatus(previousStatus) !== "no"
  ) {
    return pickRandom(
      [`${name} se désiste`, rsvpSentence(name, status)],
      random,
    );
  }
  return rsvpSentence(name, status);
}

/** Corps court pour un retournement de présence (oui → non / peut-être). */
function rsvpPresenceFlipBody(status: string): string {
  return normalizeRsvpStatus(status) === "maybe"
    ? "Passe en peut-être"
    : "Ne vient plus";
}

/**
 * Push après stabilisation d’un ou plusieurs RSVP (digest anti-spam), pour le
 * staff et les joueurs qui suivent leurs coéquipiers. Le décompte aide le
 * coach à savoir s'il a assez de monde.
 */
export function eventRsvpChangedCopy(
  params: {
    responses: RsvpDigestEntry[];
    ctx: EventPushContext;
    tally: RsvpTally;
  },
  options?: CopyPickOptions,
): PushCopy {
  const responses = params.responses.length > 0
    ? params.responses
    : [{ memberName: "Un membre", status: "none" }];
  const typeLabel = eventTypePushLabel(params.ctx.type);
  const single = responses.length === 1 ? responses[0]! : null;
  const name = single?.memberName.trim() || "Un membre";
  const flipped =
    single != null &&
    isRsvpPresenceFlip(single.previousStatus, single.status);

  const lead =
    single != null
      ? rsvpStaffTitle(name, single.status, single.previousStatus, rng(options))
      : `${responses.length} nouvelles réponses`;

  const body = flipped
    ? truncatePushBody(
        joinParts([
          `Présence : ${rsvpPresenceFlipBody(single!.status).toLowerCase()}`,
          typeDay(params.ctx),
          eventSubject(params.ctx),
        ]),
      )
    : truncatePushBody(
        joinParts([
          typeDay(params.ctx),
          eventSubject(params.ctx),
          formatRsvpTally(params.tally),
        ]),
      );

  return {
    title: fitPushTitle(lead, `Réponse · ${typeLabel}`),
    body,
  };
}

/** Entrée d’un digest multi-événements pour les coéquipiers opt-in. */
export type TeammateRsvpDigestItem = {
  responderMemberId: string;
  responderName: string;
  eventId: string;
  status: string;
  previousStatus?: string;
};

/**
 * Copy du digest coéquipiers multi-événements : une réponse = détail event ;
 * plusieurs = message court « vérifie dans l’app ».
 */
export function teammateRsvpDigestCopy(
  params: {
    items: TeammateRsvpDigestItem[];
    /** Copy détaillée quand il n’y a qu’une seule réponse (event connu). */
    singleEventCopy?: PushCopy;
  },
  options?: CopyPickOptions,
): PushCopy {
  const items = params.items;
  if (items.length <= 1) {
    return (
      params.singleEventCopy ?? {
        title: fitPushTitle("Nouvelle réponse", "Réponse"),
        body: pickRandom(TEAMMATE_DIGEST_BODIES, rng(options)),
      }
    );
  }

  const responderIds = new Set(items.map((item) => item.responderMemberId));
  const eventIds = new Set(items.map((item) => item.eventId));
  const eventCount = eventIds.size;
  const glance = pickRandom(TEAMMATE_DIGEST_BODIES, rng(options));

  if (responderIds.size === 1) {
    const name = items[0]!.responderName.trim() || "Un membre";
    const lead =
      eventCount <= 1 ? `${name} a répondu` : `${name} · ${eventCount} réponses`;
    const body =
      eventCount <= 1
        ? glance
        : `${name} a répondu à ${eventCount} convocations. ${glance}`;
    return {
      title: fitPushTitle(lead, "Réponses coéquipiers"),
      body: truncatePushBody(body),
    };
  }

  return {
    title: fitPushTitle(
      `${items.length} réponses coéquipiers`,
      "Réponses coéquipiers",
    ),
    body: glance,
  };
}

/**
 * Confirmation au parent quand la réponse de son enfant a été posée par
 * quelqu'un d'autre (autre parent, coach).
 */
export function childRsvpConfirmationCopy(params: {
  ctx: EventPushContext;
  status: string;
}): PushCopy {
  const child = params.ctx.childFirstName?.trim() || "Ton enfant";
  return {
    title: eventHeadline(params.ctx),
    body: `Réponse enregistrée pour ${child} : ${rsvpStatusLabel(params.status)}.`,
  };
}
