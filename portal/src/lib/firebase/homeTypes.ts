import type { UpcomingEvent } from "./eventService";
import type { FeeSeasonRecord, MemberFeeRecord } from "./feeService";

export type { UpcomingEvent } from "./eventService";

type FeeStatus = "paye" | "partiel" | "a_payer" | "exonere";

export type HomeKpi = {
  id: string;
  label: string;
  value: number;
  hint: string;
  tone: "neutral" | "warning" | "success" | "accent";
  /** Suffixe affiché après la valeur (ex. %, €). */
  suffix?: string;
};

export type FeeStatusSegment = {
  status: FeeStatus;
  label: string;
  count: number;
  color: string;
};

export type CollectionMonth = {
  month: string;
  cardAmount: number;
  offlineAmount: number;
};

export type AttentionItem = {
  id: string;
  severity: "high" | "medium" | "low";
  title: string;
  detail: string;
};

/** Aperçu annonce pour la colonne home admin. */
export type HomeAnnouncementPreview = {
  id: string;
  message: string;
  senderName: string;
  createdAt: Date | null;
  targetLabel: string;
};

/** Données agrégées pour la home dashboard. */
export type HomeDashboardData = {
  clubName: string;
  seasonLabel: string;
  adminDisplayName: string;
  linkedMemberId: string | null;
  /** True si l’admin entraîne au moins une équipe. */
  hasCoachedTeams: boolean;
  /** True si l’admin joue aussi dans au moins une équipe. */
  hasPlayerTeams: boolean;
  kpis: HomeKpi[];
  /** Annonces actives (aperçu colonne droite). */
  announcements: HomeAnnouncementPreview[];
  feeStatus: FeeStatusSegment[];
  collections: CollectionMonth[];
  /** Aperçu club (tous les events). */
  upcomingEvents: UpcomingEvent[];
  /** Events des équipes entraînées par l’admin. */
  coachedUpcomingEvents: UpcomingEvent[];
  /** Events des équipes où l’admin joue (hors coachées). */
  playerUpcomingEvents: UpcomingEvent[];
  attentionItems: AttentionItem[];
};

/** Équipe entraînée (home coach). */
export type CoachHomeTeam = {
  id: string;
  name: string;
  category: string;
  playerCount: number;
};

/** Ligne RSVP / attendance pour la semaine à venir (home coach). */
export type CoachWeekEventSummary = {
  id: string;
  title: string;
  startsAt: string;
  type: string;
  teamLabels: string[];
  rsvpYes: number;
  rsvpNo: number;
  rsvpPending: number;
  rsvpTotal: number;
};

/** Données home coach (scope équipes). */
export type CoachHomeDashboardData = {
  clubName: string;
  displayName: string;
  linkedMemberId: string | null;
  memberCount: number;
  teams: CoachHomeTeam[];
  /** True si le viewer joue aussi dans au moins une équipe. */
  hasPlayerTeams: boolean;
  trainingCount: number;
  /** Présence de ses équipes sur 30 jours (oui / convoqués), `null` sans données. */
  presenceRate: number | null;
  /** Events des équipes entraînées (stats RSVP équipe). */
  coachedUpcomingEvents: UpcomingEvent[];
  /** Events des équipes où il est joueur (hors équipes coachées). */
  playerUpcomingEvents: UpcomingEvent[];
  weekEvents: CoachWeekEventSummary[];
};

/** Données home joueur. */
export type PlayerHomeDashboardData = {
  clubName: string;
  displayName: string;
  linkedMemberId: string | null;
  upcomingEvents: UpcomingEvent[];
  announcements: Array<{
    id: string;
    message: string;
    senderName: string;
    createdAt: Date | null;
  }>;
  fee: MemberFeeRecord | null;
  season: FeeSeasonRecord | null;
  remainingCents: number;
};
