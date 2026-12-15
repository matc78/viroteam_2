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
  score: { us: number; them: number; forfeitByUs: boolean; forfeitByThem: boolean } | null;
}

export interface LockerPerson {
  name: string;
  photoUrl: string | null;
}

export interface LockerTeamInput {
  teamId: string;
  playerIds: string[];
  coachIds: string[];
  sparringIds: string[];
  spicy: boolean;
  people: Record<string, LockerPerson>;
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
  };
}

export interface TeamLockerStaffDoc {
  teamId: string;
  starts: RankEntry[];
  bench: RankEntry[];
}

export const LOCKER_WINDOW_DAYS = 30;
export const LOCKER_MIN_CONVOCATIONS = 3;
