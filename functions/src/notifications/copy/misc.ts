import type { CopyPickOptions, PushCopy } from "./core";
import {
  eventTypeCountLabel,
  joinParts,
  normalizeEventType,
  pickRandom,
  rng,
  truncatePushBody,
} from "./core";

/** Fin de récap hebdo sans réponse manquante. */
export const WEEKLY_OK_ENDINGS = [
  "Tout est répondu, bonne semaine !",
  "Planning clean, go.",
] as const;

/** Un event dans le récap hebdo d'une personne. */
export type WeeklyDigestItem = {
  type: string;
  dayLabel: string;
  /** `true` si une réponse est attendue (soi ou un enfant). */
  awaitingResponse: boolean;
};

/**
 * Récap du dimanche soir : ce qui attend la personne la semaine suivante et
 * les réponses manquantes. `null` si rien au programme (pas d'envoi).
 */
export function weeklyDigestCopy(
  items: WeeklyDigestItem[],
  options?: CopyPickOptions,
): PushCopy | null {
  if (items.length === 0) return null;
  const counts = new Map<string, number>();
  for (const item of items) {
    const type = normalizeEventType(item.type);
    counts.set(type, (counts.get(type) ?? 0) + 1);
  }
  const order = ["match", "tournament", "training", "meeting", "other"];
  const summary = order
    .filter((type) => counts.has(type))
    .map((type) => eventTypeCountLabel(type, counts.get(type)!))
    .join(", ");

  const pendingDays = [
    ...new Set(items.filter((item) => item.awaitingResponse).map((item) => item.dayLabel)),
  ];
  const pendingCount = items.filter((item) => item.awaitingResponse).length;
  const pendingLine =
    pendingCount === 0
      ? pickRandom(WEEKLY_OK_ENDINGS, rng(options))
      : `${pendingCount} réponse${pendingCount > 1 ? "s" : ""} attendue${pendingCount > 1 ? "s" : ""} (${pendingDays.join(", ")}). Hésite pas à checker.`;
  return {
    title: "Ta semaine",
    body: truncatePushBody(`${summary}. ${pendingLine}`),
  };
}

/** Push publication d'annonce. */
export function announcementPublishedCopy(params: {
  clubName: string;
  message: string;
}): PushCopy {
  const club = params.clubName.trim();
  return {
    title: "Nouvelle annonce",
    body: truncatePushBody(club ? `${club} · ${params.message}` : params.message),
  };
}

/** Push cotisation hebdomadaire (ton neutre, pas d'humour). */
export function feeReminderCopy(params: {
  clubName: string;
  seasonLabel: string;
  deadlineLabel?: string | null;
  overdue: boolean;
}): PushCopy {
  const season = params.seasonLabel.trim();
  const club = params.clubName.trim();
  const context = joinParts([club, season ? `Saison ${season}` : undefined]);
  if (params.overdue) {
    const detail = params.deadlineLabel
      ? `Date limite dépassée (${params.deadlineLabel}). Règle-la dès que possible.`
      : "Date limite dépassée. Règle-la dès que possible.";
    return {
      title: "Cotisation en retard",
      body: truncatePushBody(context ? `${context} · ${detail}` : detail),
    };
  }
  const detail = params.deadlineLabel
    ? `À régler avant le ${params.deadlineLabel}.`
    : "Pense à régler ta cotisation.";
  return {
    title: "Cotisation à régler",
    body: truncatePushBody(context ? `${context} · ${detail}` : detail),
  };
}

/** Texte de confirmation quand on désactive une préférence. */
export function preferenceOffWarning(
  key: "events" | "announcements" | "fees" | "rsvp" | "chat" | "weeklyDigest",
): string {
  switch (key) {
    case "events":
      return "Tu ne recevras plus les rappels (J-2, jour J) ni les notifs envoyées par les coachs.";
    case "announcements":
      return "Tu ne recevras plus de notif quand le club publie une annonce.";
    case "fees":
      return "Tu ne recevras plus les rappels de cotisation.";
    case "rsvp":
      return "Tu ne recevras plus de notif quand quelqu’un répond à une convocation.";
    case "chat":
      return "Tu ne recevras plus de notif pour les nouveaux messages.";
    case "weeklyDigest":
      return "Tu ne recevras plus le récap de la semaine le dimanche soir.";
  }
}
