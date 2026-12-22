/**
 * Moment du bilan des réponses envoyé aux coachs : 2 jours avant, la veille
 * au soir ou avec le rappel du jour J.
 */
export type CoachSummaryTiming = "j2" | "eve" | "day";

export const COACH_SUMMARY_TIMINGS: readonly CoachSummaryTiming[] = [
  "j2",
  "eve",
  "day",
];

/**
 * Préférences push (convocations / récap / annonces / cotisations / RSVP /
 * chat / bilan coach). Défauts alignés avec `functions/src/notifications/types.ts` et l'app.
 * Le map est réécrit en entier : toute clé doit être lue ici, sinon on
 * effacerait un choix fait dans l'app.
 */
export type NotificationPreferences = {
  events: boolean;
  weeklyDigest: boolean;
  announcements: boolean;
  fees: boolean;
  rsvp: boolean;
  rsvpTeammates: boolean;
  /** Résultats et changements de place de mes équipes. */
  standings: boolean;
  /** Les mêmes pour toutes les équipes du club (opt-in, admins). */
  standingsClub: boolean;
  chat: boolean;
  coachSummaryTiming: CoachSummaryTiming;
};

/** Préférences on / off (tout sauf le moment du bilan coach). */
export type NotificationToggleKey = Exclude<
  keyof NotificationPreferences,
  "coachSummaryTiming"
>;

export const DEFAULT_NOTIFICATION_PREFERENCES: NotificationPreferences = {
  events: true,
  weeklyDigest: true,
  announcements: true,
  fees: true,
  rsvp: true,
  // Réponses des coéquipiers : opt-in.
  rsvpTeammates: false,
  standings: true,
  standingsClub: false,
  chat: true,
  coachSummaryTiming: "eve",
};

/** Parse le map Firestore (clé absente = valeur par défaut). */
export function parseNotificationPreferences(
  raw: unknown,
): NotificationPreferences {
  if (!raw || typeof raw !== "object") {
    return { ...DEFAULT_NOTIFICATION_PREFERENCES };
  }
  const map = raw as Record<string, unknown>;
  const parsed = { ...DEFAULT_NOTIFICATION_PREFERENCES };
  for (const key of Object.keys(parsed) as Array<keyof NotificationPreferences>) {
    if (key === "coachSummaryTiming") continue;
    if (typeof map[key] === "boolean") parsed[key] = map[key];
  }
  // Compat legacy Functions : si `rsvp` est absent, hériter de `events`.
  if (typeof map.rsvp !== "boolean") {
    parsed.rsvp = parsed.events;
  }
  const timing = COACH_SUMMARY_TIMINGS.find(
    (value) => value === map.coachSummaryTiming,
  );
  if (timing) parsed.coachSummaryTiming = timing;
  return parsed;
}

/** Message de confirmation à la désactivation. */
export function preferenceOffWarning(
  key: NotificationToggleKey,
): string {
  switch (key) {
    case "events":
      return "Tu ne recevras plus les convocations, les rappels (2 jours avant, jour J) ni les notifs envoyées par les coachs.";
    case "weeklyDigest":
      return "Tu ne recevras plus le récap du dimanche soir. Les rappels 2 jours avant prendront le relais.";
    case "announcements":
      return "Tu ne recevras plus de notification à la publication des annonces du club.";
    case "fees":
      return "Tu ne recevras plus les rappels hebdomadaires de cotisation.";
    case "rsvp":
      return "Tu ne recevras plus de notif quand quelqu’un répond à une convocation.";
    case "rsvpTeammates":
      return "Tu ne recevras plus les réponses de tes coéquipiers.";
    case "standings":
      return "Tu ne recevras plus les résultats ni les changements de place de ton équipe.";
    case "standingsClub":
      return "Tu ne recevras plus les classements des autres équipes du club.";
    case "chat":
      return "Tu ne recevras plus de notification pour les nouveaux messages.";
  }
}
