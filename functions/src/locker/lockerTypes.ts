export type RsvpAnswer = "yes" | "maybe" | "no" | "none";

/** Événement tel que lu par le calcul du vestiaire (déjà parsé depuis Firestore). */
export interface LockerEvent {
  id: string;
  type: string;
  teamIds: string[];
  teamMemberIds: string[];
  start: Date;
  canceled: boolean;
  allTeams: boolean;
  rsvp: Record<string, RsvpAnswer>;
  /** Création de l'événement (convocation) ; `null` si absente. */
  createdAt: Date | null;
  /** Heure de la première vraie réponse par membre (repli : dernière modification). */
  firstRsvpAt: Record<string, Date>;
  score: { us: number; them: number; forfeitByUs: boolean; forfeitByThem: boolean } | null;
}

export interface LockerPerson {
  name: string;
  photoUrl: string | null;
}

/** Compteurs d'usage de l'app d'un jour (`users/{uid}/usageDays/{yyyymmdd}`). */
export interface UsageDay {
  seconds: number;
  opens: number;
}

export interface LockerTeamInput {
  teamId: string;
  playerIds: string[];
  coachIds: string[];
  sparringIds: string[];
  spicy: boolean;
  people: Record<string, LockerPerson>;
  /**
   * Usage de l'app : jours de la fenêtre par membre, et membres éligibles
   * (opt-in, hors moins de 15 ans). Absent = personne n'a opté.
   */
  usage?: { days: Record<string, UsageDay[]>; eligibleIds: string[] };
}

export interface RankEntry {
  memberId: string;
  value: number;
  rank: number | null;
}

export interface LockerPlayerStats {
  convoked: number;
  yes: number;
  absences?: number;
  streak: number;
  bestStreak: number;
  /** Réactivité aux convocations ; absent si aucune convocation mesurable. */
  reactivity?: {
    medianDelaySec?: number;
    avgLeadSec: number | null;
    unanswered?: number;
  };
  /** Usage de l'app cumulé sur la fenêtre ; comptes ayant opté seulement. */
  usage?: UsageDay;
}

export interface TeamLockerDoc {
  teamId: string;
  windowStart: Date;
  windowEnd: Date;
  players: Record<string, LockerPerson & LockerPlayerStats>;
  trophies: {
    presence: RankEntry[];
    convocations: RankEntry[];
    streak: RankEntry[];
    absences?: RankEntry[];
    quickest: RankEntry[];
    slowest?: RankEntry[];
    mostTime?: RankEntry[];
    mostOpens?: RankEntry[];
  };
  /** Membres classables de l'équipe ayant opté pour l'usage (hors moins de 15 ans). */
  usageOptedCount: number;
  /** Résumé d'équipe pour la fiche club ; `winStreak` absent sans match noté dans la saison. */
  summary?: { winStreak?: number };
}

export interface TeamLockerStaffDoc {
  teamId: string;
  starts: RankEntry[];
  /** Roi du banc ; absent si le mode piquant est coupé. */
  bench?: RankEntry[];
}

export const LOCKER_WINDOW_DAYS = 30;
export const LOCKER_MIN_CONVOCATIONS = 3;
