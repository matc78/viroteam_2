/** Types communs aux fournisseurs de fédération (volley FFVB, handball FFHB, rugby FFR). */

/** Fournisseurs de synchro supportés. */
export type FederationProviderId = "ffvb" | "ffhb" | "ffr";

/** Registre des fournisseurs (préfixe des ids d'événements et champ `source`). */
export const FEDERATION_PROVIDER_IDS: readonly FederationProviderId[] = ["ffvb", "ffhb", "ffr"];

/** Issue d'un match pour une équipe. */
export type MatchOutcome = "win" | "draw" | "loss";

/** Une ligne du classement d'une poule. */
export type PoolStandingRow = {
  key: string;
  rank: number;
  name: string;
  points: number;
  played: number;
  won: number;
  lost: number;
  forfeits: number;
  wins30: number;
  wins31: number;
  wins32: number;
  losses23: number;
  losses13: number;
  losses03: number;
  setsFor: number;
  setsAgainst: number;
  pointsFor: number;
  pointsAgainst: number;
  /** Nuls (0 au volley). */
  drawn: number;
  /** Points / buts marqués (0 si non publié). */
  scoreFor: number;
  /** Points / buts encaissés (0 si non publié). */
  scoreAgainst: number;
  /** Derniers résultats, du plus ancien au plus récent (`[]` si non publié). */
  recentResults: MatchOutcome[];
  /** Bonus offensif (0 hors rugby). */
  bonusOffensive: number;
  /** Bonus défensif (0 hors rugby). */
  bonusDefensive: number;
};

/** Score publié d'un match (du point de vue recevant / visiteur). */
export type PoolMatchScore = {
  home: number;
  away: number;
  sets: string[];
  /** Équipe déclarée forfait (`P` sur le site), le cas échéant. */
  forfeit?: "home" | "away";
};

/** Un match de la poule. */
export type PoolMatch = {
  code: string;
  round: number;
  /** `YYYY-MM-DD`, `null` si non encore programmé. */
  date: string | null;
  /** `HH:mm`, `null` si non encore programmé. */
  time: string | null;
  homeKey: string;
  homeName: string;
  awayKey: string;
  awayName: string;
  venue: string | null;
  score: PoolMatchScore | null;
};

/** Équipe d'une poule. */
export type PoolTeam = {
  key: string;
  name: string;
  /** Identifiants propres au fournisseur. */
  externalIds?: Record<string, string>;
};

/** Données lues pour une poule. `teams` est absent au volley (déduit par `poolTeams`). */
export type PoolData = {
  poolLabel: string;
  standings: PoolStandingRow[];
  matches: PoolMatch[];
  teams?: PoolTeam[];
};
