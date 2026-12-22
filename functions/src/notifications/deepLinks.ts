/**
 * Construit les deep links app (`viroteam://…`) inclus dans le payload data.
 */

/** Cible optionnelle d'un lien planning : event à mettre en avant, enfant à sélectionner. */
export type PlanningLinkTarget = {
  eventId?: string;
  /** Fiche membre concernée quand la push s'adresse à un parent. */
  memberId?: string;
};

/** Planning au jour de l'événement, avec l'event mis en avant si fourni. */
export function planningDeepLink(
  clubId: string,
  dateIdYyyyMmDd: string,
  target: PlanningLinkTarget = {},
): string {
  return `viroteam://planning?${planningQuery(clubId, dateIdYyyyMmDd, target)}`;
}

/** Équivalent portail de [planningDeepLink] (`webpush.fcmOptions.link`). */
export function planningWebPath(
  clubId: string,
  dateIdYyyyMmDd: string,
  target: PlanningLinkTarget = {},
): string {
  return `/planning?${planningQuery(clubId, dateIdYyyyMmDd, target)}`;
}

/** Planning de l'utilisateur, tous clubs confondus (récap hebdo). */
export function memberPlanningDeepLink(): string {
  return "viroteam://planning";
}

function planningQuery(
  clubId: string,
  dateIdYyyyMmDd: string,
  target: PlanningLinkTarget,
): string {
  const params = [
    `clubId=${encodeURIComponent(clubId)}`,
    `date=${encodeURIComponent(dateIdToIsoDate(dateIdYyyyMmDd))}`,
  ];
  if (target.eventId) params.push(`eventId=${encodeURIComponent(target.eventId)}`);
  if (target.memberId) {
    params.push(`memberId=${encodeURIComponent(target.memberId)}`);
  }
  return params.join("&");
}

/** Event à encadrer sur la home après un tap sur une push RSVP. */
export type RsvpHighlight = { eventId: string; status: string };

/** Plafond d'events encadrés portés par un lien (taille du payload). */
export const RSVP_HIGHLIGHT_MAX = 10;

const RSVP_HIGHLIGHT_STATUSES = new Set(["yes", "no", "maybe"]);

/**
 * Ajoute à un lien planning les events à encadrer sur la home
 * (`rsvpHighlights=<eventId>:<statut>,…` + `rsvpClubId`). Une app récente
 * ouvre alors la home ; une ancienne ignore ces paramètres et garde le lien
 * d'origine. Les retours à « sans réponse » ne sont pas encadrés.
 */
export function withRsvpHighlights(
  deepLink: string,
  clubId: string,
  highlights: RsvpHighlight[],
): string {
  const kept = highlights
    .filter(
      (highlight) =>
        highlight.eventId.trim().length > 0 &&
        RSVP_HIGHLIGHT_STATUSES.has(highlight.status),
    )
    .slice(0, RSVP_HIGHLIGHT_MAX);
  if (kept.length === 0) return deepLink;
  const encoded = kept
    .map((highlight) => `${highlight.eventId.trim()}:${highlight.status}`)
    .join(",");
  const separator = deepLink.includes("?") ? "&" : "?";
  return (
    `${deepLink}${separator}rsvpClubId=${encodeURIComponent(clubId)}` +
    `&rsvpHighlights=${encodeURIComponent(encoded)}`
  );
}

/**
 * Statut le plus récent par event (ordre d'apparition conservé) : plusieurs
 * réponses sur un même event → la dernière gagne.
 */
export function latestStatusByEvent(
  items: Array<{ eventId: string; status: string; atMs: number }>,
): RsvpHighlight[] {
  const latest = new Map<string, { status: string; atMs: number }>();
  for (const item of items) {
    const current = latest.get(item.eventId);
    if (!current || item.atMs >= current.atMs) {
      latest.set(item.eventId, { status: item.status, atMs: item.atMs });
    }
  }
  return [...latest].map(([eventId, value]) => ({
    eventId,
    status: value.status,
  }));
}

/** Accueil / home du club. */
export function homeDeepLink(clubId: string): string {
  return `viroteam://home?clubId=${encodeURIComponent(clubId)}`;
}

/** Onglet cotisation. */
export function feesDeepLink(clubId: string): string {
  return `viroteam://fees?clubId=${encodeURIComponent(clubId)}`;
}

/** Classement de la poule d'une équipe. */
export function standingsDeepLink(clubId: string, teamId: string): string {
  return (
    `viroteam://standings?clubId=${encodeURIComponent(clubId)}` +
    `&teamId=${encodeURIComponent(teamId)}`
  );
}

/** Convertit `YYYYMMDD` → `YYYY-MM-DD` (fallback = entrée brute). */
export function dateIdToIsoDate(dateId: string): string {
  const trimmed = dateId.trim();
  if (/^\d{8}$/.test(trimmed)) {
    return `${trimmed.slice(0, 4)}-${trimmed.slice(4, 6)}-${trimmed.slice(6, 8)}`;
  }
  return trimmed;
}

/** Convertit un Date (UTC millis) en `YYYYMMDD` Europe/Paris. */
export function parisDateId(date: Date): string {
  const parts = parisDateParts(date);
  return `${parts.year}${pad2(parts.month)}${pad2(parts.day)}`;
}

/** Libellé FR court d'une date Paris (ex. « lun. 8 sept. »). */
export function parisDateLabel(date: Date): string {
  return new Intl.DateTimeFormat("fr-FR", {
    timeZone: "Europe/Paris",
    weekday: "short",
    day: "numeric",
    month: "short",
  }).format(date);
}

/** Libellé jour/mois à partir d'une dateId `YYYYMMDD` (ex. « 19/09 »). */
export function dateIdToDayMonthLabel(dateId: string): string {
  const iso = dateIdToIsoDate(dateId);
  const match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(iso);
  if (!match) return iso;
  return `${match[3]}/${match[2]}`;
}

/** Ajoute `days` calendaires à une dateId Paris `YYYYMMDD`. */
export function addDaysToDateId(dateId: string, days: number): string {
  const iso = dateIdToIsoDate(dateId);
  const [y, m, d] = iso.split("-").map(Number);
  // Midi UTC pour éviter les bascules DST en bordure.
  const base = new Date(Date.UTC(y!, m! - 1, d!, 12, 0, 0));
  base.setUTCDate(base.getUTCDate() + days);
  return parisDateId(base);
}

export type ParisDateParts = {
  year: number;
  month: number;
  day: number;
  hour: number;
  minute: number;
};

/** Parties calendaires Europe/Paris d'un instant. */
export function parisDateParts(date: Date): ParisDateParts {
  const fmt = new Intl.DateTimeFormat("en-GB", {
    timeZone: "Europe/Paris",
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
    hour: "2-digit",
    minute: "2-digit",
    hourCycle: "h23",
  });
  const parts = fmt.formatToParts(date);
  const lookup = (type: Intl.DateTimeFormatPartTypes): number => {
    const value = parts.find((part) => part.type === type)?.value;
    return Number(value ?? 0);
  };
  return {
    year: lookup("year"),
    month: lookup("month"),
    day: lookup("day"),
    hour: lookup("hour"),
    minute: lookup("minute"),
  };
}

/**
 * Instant approximatif de début d'event (date Firestore minuit + startTime HH:mm)
 * interprété en Europe/Paris.
 */
export function eventStartsAtParis(params: {
  date: Date;
  startTime?: string | null;
}): Date {
  const dateId = parisDateId(params.date);
  const iso = dateIdToIsoDate(dateId);
  const [y, m, d] = iso.split("-").map(Number);
  const time = (params.startTime ?? "00:00").trim();
  const match = /^(\d{1,2}):(\d{2})$/.exec(time);
  const hour = match ? Number(match[1]) : 0;
  const minute = match ? Number(match[2]) : 0;
  // Construit un ISO avec offset Paris via format inverse : on utilise
  // une heuristique UTC+1/+2 via le décalage observé à midi ce jour-là.
  const noonUtc = new Date(Date.UTC(y!, m! - 1, d!, 12, 0, 0));
  const parisAtNoon = parisDateParts(noonUtc);
  const offsetHours = 12 - parisAtNoon.hour;
  return new Date(Date.UTC(y!, m! - 1, d!, hour - offsetHours, minute, 0));
}

/** Nombre de jours calendaires Paris entre « aujourd'hui » et `eventDateId`. */
export function calendarDaysUntil(params: {
  now: Date;
  eventDateId: string;
}): number {
  const todayId = parisDateId(params.now);
  const todayIso = dateIdToIsoDate(todayId);
  const eventIso = dateIdToIsoDate(params.eventDateId);
  const [ty, tm, td] = todayIso.split("-").map(Number);
  const [ey, em, ed] = eventIso.split("-").map(Number);
  const todayUtc = Date.UTC(ty!, tm! - 1, td!);
  const eventUtc = Date.UTC(ey!, em! - 1, ed!);
  return Math.round((eventUtc - todayUtc) / (24 * 60 * 60 * 1000));
}

function pad2(value: number): string {
  return value.toString().padStart(2, "0");
}

/** Libellé court d'une dateId `YYYYMMDD` avec le jour (ex. « jeu. 23/10 »). */
export function dateIdToShortDayLabel(dateId: string): string {
  const iso = dateIdToIsoDate(dateId);
  const match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(iso);
  if (!match) return iso;
  const weekday = new Intl.DateTimeFormat("fr-FR", {
    timeZone: "UTC",
    weekday: "short",
  }).format(
    new Date(Date.UTC(Number(match[1]), Number(match[2]) - 1, Number(match[3]), 12)),
  );
  return `${weekday} ${match[3]}/${match[2]}`;
}

/** Jour de semaine d'une dateId `YYYYMMDD` (0 = dimanche … 6 = samedi). */
export function dateIdWeekday(dateId: string): number {
  const iso = dateIdToIsoDate(dateId);
  const [y, m, d] = iso.split("-").map(Number);
  return new Date(Date.UTC(y!, m! - 1, d!, 12)).getUTCDay();
}

/** Heure Firestore `HH:mm` → libellé FR « 18h00 » (vide si absente / invalide). */
export function formatTimeFr(time: string | null | undefined): string {
  const match = /^(\d{1,2}):(\d{2})$/.exec(String(time ?? "").trim());
  if (!match) return "";
  return `${Number(match[1])}h${match[2]}`;
}
