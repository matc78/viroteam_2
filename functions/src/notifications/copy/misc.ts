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

/** Évolution d'une équipe à annoncer. */
export type StandingsCopyItem = {
  teamName: string;
  rank: { from: number; to: number } | null;
  results: { won: number; drawn: number; lost: number } | null;
};

const RESULT_COPY = {
  won: {
    label: "Victoire",
    verb: "gagne",
    message: "Bravo pour ta victoire !!!",
  },
  drawn: {
    label: "Match nul",
    verb: "fait match nul",
    message: "Match nul, pff c'est nul.",
  },
  lost: {
    label: "Défaite",
    verb: "perd",
    message: "Dommage champion, on se prépare pour le prochain match.",
  },
} as const;

/** « 1er », « 2e »… */
function ordinal(rank: number): string {
  return rank === 1 ? "1er" : `${rank}e`;
}

/** Textes du résultat ; un bilan si des matchs d'issues différentes arrivent ensemble. */
function resultCopy(
  results: NonNullable<StandingsCopyItem["results"]>,
): { label: string; verb: string; message: string } {
  const outcomes = (["won", "drawn", "lost"] as const).filter(
    (outcome) => results[outcome] > 0,
  );
  if (outcomes.length === 1) return RESULT_COPY[outcomes[0]];
  const count = results.won + results.drawn + results.lost;
  const tally = outcomes
    .map((outcome) => `${results[outcome]} ${RESULT_COPY[outcome].label.toLowerCase()}`)
    .join(", ");
  return {
    label: `${count} résultats`,
    verb: `a joué ${count} matchs`,
    message: `${count} matchs de plus au compteur : ${tally}.`,
  };
}

/**
 * Push du classement : résultat d'un match et / ou nouveau rang, dans un seul
 * message. Plusieurs équipes de la même poule → une seule liste.
 */
export function standingsChangeCopy(items: StandingsCopyItem[]): PushCopy {
  if (items.length > 1) {
    const parts = items.map(({ teamName, rank, results }) => {
      const facts = [
        results ? resultCopy(results).verb : null,
        rank ? `passe ${ordinal(rank.to)}` : null,
      ].filter(Boolean);
      return `${teamName} ${facts.join(" et ")}`;
    });
    return {
      title: "Ça bouge au classement",
      body: truncatePushBody(`${parts.join(", ")}.`),
    };
  }
  const { teamName, rank, results } = items[0];
  const result = results ? resultCopy(results) : null;
  const sentences: string[] = result ? [result.message] : [];
  if (rank) {
    const places = Math.abs(rank.from - rank.to);
    const plural = places > 1 ? "s" : "";
    const moved = rank.to < rank.from ? "gagnée" : "perdue";
    sentences.push(
      `${places} place${plural} ${moved}${plural} au classement (${ordinal(rank.from)} avant).`,
    );
  }
  return {
    title: rank
      ? `${teamName} passe ${ordinal(rank.to)}`
      : `${teamName} · ${result?.label ?? "Classement"}`,
    body: truncatePushBody(sentences.join(" ")),
  };
}
