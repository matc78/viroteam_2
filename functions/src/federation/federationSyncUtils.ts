import * as crypto from "crypto";
import { preferVenue } from "./ffvbMatchSheet";
import {
  FEDERATION_PROVIDER_IDS,
  type FederationProviderId,
  type PoolData,
  type PoolMatch,
  type PoolStandingRow,
  type PoolTeam,
} from "./federationTypes";

/**
 * Plan de synchronisation des matchs d'une équipe liée à une poule fédérale
 * (fonctions pures). La synchro ne touche qu'aux champs « fédé » ; RDV,
 * convocations, RSVP et exclusions restent au coach.
 */

/** Score d'un match du point de vue de l'équipe du club. */
export type TeamMatchScore = {
  us: number;
  them: number;
  /** Sets « nous-eux » (`25-18`). */
  sets: string[];
  forfeit?: "us" | "them";
};

/** Champs d'événement alimentés par la fédération. */
export type FederationEventFields = {
  /** `YYYY-MM-DD` (l'appelant écrit `date` à minuit UTC). */
  dateIso: string;
  dateId: string;
  startTime: string | null;
  matchVenue: "home" | "away";
  location: string | null;
  opponentName: string;
  score: TeamMatchScore | null;
};

/** Champs fédé déjà stockés sur un événement existant. */
export type ExistingFederationEvent = {
  dateId: string | null;
  startTime: string | null;
  matchVenue: string | null;
  location: string | null;
  opponentName: string | null;
  score: TeamMatchScore | null;
  canceled: boolean;
  /**
   * Empreinte du patch fédé déjà proposé au rétablissement
   * (`federationPendingChange.fingerprint`), `null` si aucun.
   */
  pendingFingerprint?: string | null;
};

/** Modifications à appliquer à un événement existant. */
export type FederationEventPatch = Partial<FederationEventFields>;

export type TeamSyncPlan = {
  creates: { eventId: string; fields: FederationEventFields; matchCode: string }[];
  updates: { eventId: string; patch: FederationEventPatch; matchCode: string }[];
  /**
   * Matchs dont l’event local est annulé : la synchro n’écrit pas l’event,
   * mais expose le patch pour une notice « rétablir ».
   */
  pendingRestores: {
    eventId: string;
    patch: FederationEventPatch;
    matchCode: string;
    fingerprint: string;
  }[];
  /**
   * Events dont la proposition de rétablissement est périmée (fédé revenue à
   * l'état local, ou event déjà rétabli) : `federationPendingChange` à effacer
   * et notices « rétablir » à clore.
   */
  clearedPendings: string[];
  unchanged: number;
  /** Événements fédéraux de l'équipe absents de la poule (journalisés, jamais annulés). */
  missing: string[];
};

/**
 * Vrai pour un événement importé par la synchro fédérale de `teamId`
 * (`source` du registre et id `{source}_{teamId}_…`) : jamais un match saisi à la main.
 */
export function isImportedFederationEvent(eventId: string, source: unknown, teamId: string): boolean {
  return (
    typeof source === "string" &&
    (FEDERATION_PROVIDER_IDS as readonly string[]).includes(source) &&
    eventId.startsWith(`${source}_${teamId}_`)
  );
}

/** Id déterministe de l'événement d'un match pour une équipe du club. */
export function federationEventId(
  provider: FederationProviderId,
  teamId: string,
  matchCode: string,
): string {
  return `${provider}_${teamId}_${matchCode.replace(/[^A-Za-z0-9]/g, "")}`;
}

/** Champs d'événement d'un match pour l'équipe `teamKey`, `null` si elle n'y joue pas ou s'il n'est pas programmé. */
export function toEventFields(match: PoolMatch, teamKey: string): FederationEventFields | null {
  const isHome = match.homeKey === teamKey;
  const isAway = match.awayKey === teamKey;
  if ((!isHome && !isAway) || !match.date) return null;

  let score: TeamMatchScore | null = null;
  if (match.score) {
    const us = isHome ? match.score.home : match.score.away;
    const them = isHome ? match.score.away : match.score.home;
    score = {
      us,
      them,
      sets: match.score.sets.map((set) => {
        const [home, away] = set.split("-");
        return isHome ? `${home}-${away}` : `${away}-${home}`;
      }),
    };
    if (match.score.forfeit) {
      const forfeitIsHome = match.score.forfeit === "home";
      score.forfeit = forfeitIsHome === isHome ? "us" : "them";
    }
  }

  return {
    dateIso: match.date,
    dateId: match.date.replace(/-/g, ""),
    startTime: match.time,
    matchVenue: isHome ? "home" : "away",
    location: match.venue,
    opponentName: isHome ? match.awayName : match.homeName,
    score,
  };
}

function sameScore(a: TeamMatchScore | null, b: TeamMatchScore | null): boolean {
  return JSON.stringify(a ?? null) === JSON.stringify(b ?? null);
}

/**
 * True si le patch ne porte que le score : pas de notice « modif appliquée »
 * ni d'offre de rétablissement (spec : score = ni push ni notice seul).
 */
export function isScoreOnlyPatch(patch: FederationEventPatch): boolean {
  const keys = Object.keys(patch);
  return keys.length > 0 && keys.every((key) => key === "score");
}

/**
 * True si le match est passé, à sa date locale comme à sa date fédé
 * (`YYYYMMDD` comparables en chaîne). Sans `todayDateId`, jamais passé.
 */
export function isPastMatch(
  currentDateId: string | null,
  federationDateId: string,
  todayDateId: string | undefined,
): boolean {
  if (!todayDateId) return false;
  const latest =
    currentDateId && currentDateId > federationDateId ? currentDateId : federationDateId;
  return latest < todayDateId;
}

/** Empreinte courte et stable d'un patch fédé (dédoublonnage notices / push). */
export function federationPatchFingerprint(patch: FederationEventPatch): string {
  return crypto
    .createHash("sha256")
    .update(JSON.stringify(patch))
    .digest("hex")
    .slice(0, 12);
}

/**
 * Calcule le patch fédé entre l’état local et les champs poule (salle
 * absente côté fédé ne remplace jamais une salle connue).
 */
export function federationPatchFor(
  current: ExistingFederationEvent,
  fields: FederationEventFields,
): FederationEventPatch {
  const patch: FederationEventPatch = {};
  if (current.dateId !== fields.dateId) {
    patch.dateIso = fields.dateIso;
    patch.dateId = fields.dateId;
  }
  if (fields.startTime && current.startTime !== fields.startTime) {
    patch.startTime = fields.startTime;
  }
  if (current.matchVenue !== fields.matchVenue) patch.matchVenue = fields.matchVenue;
  if (fields.location && current.location !== fields.location) {
    patch.location = fields.location;
  }
  if (current.opponentName !== fields.opponentName) {
    patch.opponentName = fields.opponentName;
  }
  if (fields.score && !sameScore(current.score, fields.score)) {
    patch.score = fields.score;
  }
  return patch;
}

/** Entrées de diff lisibles pour une notice planning. */
export type FederationChangeLine = {
  field: string;
  from: string | null;
  to: string | null;
};

/** Convertit un patch + état local en lignes de changement pour l’UI. */
export function describeFederationPatch(
  current: ExistingFederationEvent,
  patch: FederationEventPatch,
): FederationChangeLine[] {
  const lines: FederationChangeLine[] = [];
  if (patch.dateId || patch.dateIso) {
    lines.push({
      field: "date",
      from: current.dateId,
      to: patch.dateId ?? patch.dateIso?.replace(/-/g, "") ?? null,
    });
  }
  if (patch.startTime) {
    lines.push({
      field: "startTime",
      from: current.startTime,
      to: patch.startTime,
    });
  }
  if (patch.matchVenue) {
    lines.push({
      field: "matchVenue",
      from: current.matchVenue,
      to: patch.matchVenue,
    });
  }
  if (patch.location) {
    lines.push({
      field: "location",
      from: current.location,
      to: patch.location,
    });
  }
  if (patch.opponentName) {
    lines.push({
      field: "opponentName",
      from: current.opponentName,
      to: patch.opponentName,
    });
  }
  if (patch.score) {
    lines.push({
      field: "score",
      from: current.score
        ? `${current.score.us}-${current.score.them}`
        : null,
      to: `${patch.score.us}-${patch.score.them}`,
    });
  }
  return lines;
}

/** Résumé FR court d’un patch (corps de notice / push). */
export function summarizeFederationChanges(changes: FederationChangeLine[]): string {
  if (changes.length === 0) return "Le match a changé côté fédération.";
  const parts = changes.map((change) => {
    switch (change.field) {
      case "date":
        return change.from && change.to
          ? `date ${change.from} → ${change.to}`
          : "date mise à jour";
      case "startTime":
        return change.from && change.to
          ? `heure ${change.from} → ${change.to}`
          : `heure ${change.to ?? ""}`.trim();
      case "matchVenue":
        return change.to === "home"
          ? "passé à domicile"
          : change.to === "away"
            ? "passé à l’extérieur"
            : "domicile / extérieur mis à jour";
      case "location":
        return change.to ? `salle : ${change.to}` : "salle mise à jour";
      case "opponentName":
        return change.to ? `adversaire : ${change.to}` : "adversaire mis à jour";
      case "score":
        return change.to ? `score ${change.to}` : "score mis à jour";
      default:
        return change.field;
    }
  });
  return parts.join(" · ");
}

/**
 * Compare les matchs de la poule aux événements déjà créés pour l'équipe.
 * `existing` : événements fédéraux de l'équipe, indexés par id. Une salle
 * absente côté fédé ne remplace jamais une salle connue.
 *
 * `previousMatches` : matchs de la synchro précédente. Un match déjà
 * importable alors mais sans événement a été supprimé par le coach : il
 * n'est pas recréé.
 */
export function planTeamSync(params: {
  provider: FederationProviderId;
  teamId: string;
  teamKey: string;
  matches: PoolMatch[];
  existing: Map<string, ExistingFederationEvent>;
  previousMatches?: PoolMatch[];
  /** Aujourd'hui `YYYYMMDD` (Paris) : un annulé passé n'est jamais proposé. */
  todayDateId?: string;
}): TeamSyncPlan {
  const plan: TeamSyncPlan = {
    creates: [],
    updates: [],
    pendingRestores: [],
    clearedPendings: [],
    unchanged: 0,
    missing: [],
  };
  const seen = new Set<string>();
  const alreadyImported = new Set(
    (params.previousMatches ?? [])
      .filter((match) => toEventFields(match, params.teamKey) != null)
      .map((match) => match.code),
  );

  for (const match of params.matches) {
    const fields = toEventFields(match, params.teamKey);
    if (!fields) continue;
    const eventId = federationEventId(params.provider, params.teamId, match.code);
    seen.add(eventId);
    const current = params.existing.get(eventId);
    if (!current) {
      if (!alreadyImported.has(match.code)) {
        plan.creates.push({ eventId, fields, matchCode: match.code });
      }
      continue;
    }

    const patch = federationPatchFor(current, fields);
    const hasPatch = Object.keys(patch).length > 0;
    const pendingFingerprint = current.pendingFingerprint ?? null;
    // Un annulé ne se propose au rétablissement que pour un vrai changement
    // de programme (pas un score seul) d'un match pas encore passé.
    const restorable =
      hasPatch &&
      !isScoreOnlyPatch(patch) &&
      !isPastMatch(current.dateId, fields.dateId, params.todayDateId);
    if (pendingFingerprint && (!current.canceled || !restorable)) {
      plan.clearedPendings.push(eventId);
    }
    if (!hasPatch) {
      plan.unchanged += 1;
      continue;
    }

    if (current.canceled) {
      if (!restorable) {
        plan.unchanged += 1;
        continue;
      }
      const fingerprint = federationPatchFingerprint(patch);
      // Déjà proposé tel quel : ni réécriture, ni nouvelle notice, ni push.
      if (fingerprint === pendingFingerprint) {
        plan.unchanged += 1;
        continue;
      }
      plan.pendingRestores.push({
        eventId,
        patch,
        matchCode: match.code,
        fingerprint,
      });
      continue;
    }

    plan.updates.push({ eventId, patch, matchCode: match.code });
  }

  for (const eventId of params.existing.keys()) {
    if (!seen.has(eventId)) plan.missing.push(eventId);
  }
  return plan;
}

/**
 * Équipes de la poule : `data.teams` tel que fourni (même ordre), sinon le
 * classement trié par rang, sinon les matchs triés par nom.
 */
export function poolTeams(data: PoolData): PoolTeam[] {
  const { standings, matches } = data;
  if (data.teams) return data.teams;
  if (standings.length > 0) {
    return [...standings]
      .sort((a, b) => a.rank - b.rank)
      .map((row) => ({ key: row.key, name: row.name }));
  }
  const byKey = new Map<string, string>();
  for (const match of matches) {
    byKey.set(match.homeKey, match.homeName);
    byKey.set(match.awayKey, match.awayName);
  }
  return [...byKey.entries()]
    .map(([key, name]) => ({ key, name }))
    .sort((a, b) => a.name.localeCompare(b.name, "fr"));
}

/**
 * Fusionne les matchs lus avec ceux déjà stockés : une salle connue (surtout
 * une adresse complète déjà enrichie) est conservée si la fédé ne la publie
 * plus ou ne renvoie que le nom court.
 */
export function mergePoolMatches(
  fresh: PoolMatch[],
  previous: PoolMatch[],
): PoolMatch[] {
  const previousVenues = new Map(previous.map((match) => [match.code, match.venue]));
  return fresh.map((match) => {
    const venue = preferVenue(match.venue, previousVenues.get(match.code));
    return venue === match.venue ? match : { ...match, venue };
  });
}

/**
 * Convocations des matchs créés par la liaison : joueurs et coachs de
 * l'équipe, moins les joueurs décochés par le coach ([excludedPlayerIds]).
 * Seuls des joueurs du roster peuvent être exclus (les coachs restent).
 */
export function importConvocation(params: {
  playerIds: string[];
  coachIds: string[];
  excludedPlayerIds: string[];
}): { teamMemberIds: string[]; excludedMemberIds: string[] } {
  const coaches = new Set(params.coachIds);
  const roster = new Set(params.playerIds);
  const excluded = new Set(
    params.excludedPlayerIds.filter((id) => roster.has(id) && !coaches.has(id)),
  );
  const teamMemberIds = [...new Set([...params.playerIds, ...params.coachIds])]
    .filter((id) => !excluded.has(id));
  return { teamMemberIds, excludedMemberIds: [...excluded] };
}

/**
 * Message d'erreur si la synchro remplacerait une liste précédente non vide
 * (matchs, classement) par une liste vide : page fédérale inattendue plutôt
 * que poule réellement vidée. `null` si l'écriture est sans danger.
 */
export function emptyOverwriteError(params: {
  previousMatches: number;
  nextMatches: number;
  previousStandings: number;
  nextStandings: number;
}): string | null {
  if (params.previousMatches > 0 && params.nextMatches === 0) {
    return "La fédération ne renvoie plus aucun match : données précédentes conservées";
  }
  if (params.previousStandings > 0 && params.nextStandings === 0) {
    return "La fédération ne renvoie plus de classement : données précédentes conservées";
  }
  return null;
}

/** Ligne de classement enrichie de son rang de référence (flèches de la semaine). */
export type PoolStandingRowWithMovement = PoolStandingRow & {
  /** Rang avant les changements de la semaine en cours, `null` si inconnu. */
  previousRank: number | null;
};

/**
 * Lundi (`YYYYMMDD`) de la semaine de [dateId] (`YYYYMMDD`) : identifiant de
 * semaine des flèches de classement.
 */
export function weekIdOf(dateId: string): string {
  const year = Number(dateId.slice(0, 4));
  const month = Number(dateId.slice(4, 6));
  const day = Number(dateId.slice(6, 8));
  const date = new Date(Date.UTC(year, month - 1, day));
  const sinceMonday = (date.getUTCDay() + 6) % 7;
  date.setUTCDate(date.getUTCDate() - sinceMonday);
  const pad = (value: number) => String(value).padStart(2, "0");
  return `${date.getUTCFullYear()}${pad(date.getUTCMonth() + 1)}${pad(date.getUTCDate())}`;
}

function numberOrNull(value: unknown): number | null {
  return typeof value === "number" && Number.isFinite(value) ? value : null;
}

/**
 * Pose `previousRank` sur chaque ligne du nouveau classement. Le rang de
 * référence est figé au premier changement de classement d'une nouvelle
 * semaine (= classement de fin de la semaine précédente) ; les changements
 * suivants de la même semaine (plusieurs matchs le week-end) le gardent, et
 * les flèches restent affichées jusqu'aux matchs de la semaine suivante.
 * [previousRows] : lignes brutes du document `standings` précédent ;
 * [previousWeekId] : semaine où ce rang de référence a été figé.
 */
export function applyRankMovement(params: {
  previousRows: unknown[];
  previousWeekId: string | null;
  nextRows: PoolStandingRow[];
  weekId: string;
}): { rows: PoolStandingRowWithMovement[]; rankWeekId: string | null } {
  const previousByKey = new Map<string, Record<string, unknown>>();
  for (const raw of params.previousRows) {
    if (!raw || typeof raw !== "object") continue;
    const row = raw as Record<string, unknown>;
    if (typeof row.key === "string") previousByKey.set(row.key, row);
  }
  if (previousByKey.size === 0) {
    return {
      rows: params.nextRows.map((row) => ({ ...row, previousRank: null })),
      rankWeekId: null,
    };
  }
  const changed =
    previousByKey.size !== params.nextRows.length ||
    params.nextRows.some((row) => {
      const before = previousByKey.get(row.key);
      return (
        !before ||
        before.rank !== row.rank ||
        before.points !== row.points ||
        before.played !== row.played
      );
    });
  const freeze = changed && params.previousWeekId !== params.weekId;
  return {
    rows: params.nextRows.map((row) => {
      const before = previousByKey.get(row.key);
      if (!before) return { ...row, previousRank: null };
      if (freeze) {
        const rank = numberOrNull(before.rank);
        return { ...row, previousRank: rank != null && rank > 0 ? rank : null };
      }
      return { ...row, previousRank: numberOrNull(before.previousRank) };
    }),
    rankWeekId: freeze ? params.weekId : params.previousWeekId,
  };
}

/**
 * Vrai si la poule a un match aujourd'hui, commencé (ou sans horaire) et
 * sans score publié : la synchro « jour de match » la rafraîchit alors
 * souvent pour que le classement bouge dès la saisie du score.
 * [todayIso] : `YYYY-MM-DD` Paris ; [nowTime] : `HH:mm` Paris.
 */
export function poolHasMatchInProgress(
  matches: PoolMatch[],
  todayIso: string,
  nowTime: string,
): boolean {
  return matches.some(
    (match) =>
      match.date === todayIso &&
      match.score == null &&
      (match.time == null || match.time <= nowTime),
  );
}
