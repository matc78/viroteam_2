import { createHash } from "crypto";
import type { Firestore } from "firebase-admin/firestore";
import { stringArray, uniq } from "../common";
import { ClubDirectory } from "../notifications/audience";
import { standingsChangeCopy } from "../notifications/copy";
import { standingsDeepLink } from "../notifications/deepLinks";
import { buildPushData, loadPreferences, sendPushToUids } from "../notifications/send";
import {
  DEFAULT_NOTIFICATION_PREFERENCES,
  type NotificationPreferences,
} from "../notifications/types";
import type { PoolStandingRow } from "./federationTypes";

/** Résultats entrés au classement depuis la synchro précédente. */
export type NewResults = { won: number; drawn: number; lost: number };

/** Ce qui a changé pour une équipe : son rang, un match de plus, ou les deux. */
export type StandingsMove = {
  rank: { from: number; to: number } | null;
  results: NewResults | null;
};

/** Évolution d'une équipe du club dans sa poule. */
export type StandingsChange = StandingsMove & {
  clubId: string;
  teamId: string;
  teamName: string;
  /** Clé de l'équipe dans la poule. */
  teamKey: string;
  poolKey: string;
};

/** Comptes concernés par le classement d'une équipe. */
export type StandingsAudience = {
  /** Joueurs, coachs et parents de l'équipe. */
  followerUids: string[];
  /** Admins du club (opt-in `standingsClub`). */
  adminUids: string[];
};

/** Une notification à envoyer : mêmes équipes pour tous ses destinataires. */
export type StandingsNotice = {
  uids: string[];
  preferenceKey: "standings" | "standingsClub";
  changes: StandingsChange[];
};

/**
 * Identifiant de la poule liée à une équipe : URL canonique, sinon
 * `fournisseur|saison|poule` (même règle que `TeamFederationLink.poolKey`).
 */
export function poolKeyOf(team: Record<string, unknown>): string {
  const federation = (team.federation ?? {}) as Record<string, unknown>;
  if (typeof federation.url === "string" && federation.url) return federation.url;
  return [
    federation.provider,
    federation.season ?? "",
    federation.pool ?? federation.teamKey,
  ].join("|");
}

function countOf(row: unknown, field: string): number {
  const value = (row as Record<string, unknown>)[field];
  return typeof value === "number" && Number.isFinite(value) ? value : 0;
}

/** Matchs ajoutés au bilan ; `null` sans match joué de plus. */
function newResultsOf(before: unknown, after: unknown): NewResults | null {
  if (countOf(after, "played") <= countOf(before, "played")) return null;
  const added = (field: string) =>
    Math.max(0, countOf(after, field) - countOf(before, field));
  const results = { won: added("won"), drawn: added("drawn"), lost: added("lost") };
  if (results.won + results.drawn + results.lost > 0) return results;
  // Forfait compté à part des défaites par certaines fédés.
  return added("forfeits") > 0 ? { ...results, lost: 1 } : null;
}

/**
 * Évolution de [teamKey] entre deux classements : rang changé et / ou match
 * de plus. `null` si rien ne la concerne, ou si elle n'était pas dans le
 * classement précédent. Un rang 0 (non classée) ne compte pas comme un rang.
 * Deux classements ne se comparent que dans la même poule : une poule
 * enregistrée différente ou inconnue (ancien document) → `null`.
 */
export function standingsMoveOf(params: {
  previousPoolKey: string | null;
  poolKey: string;
  previousRows: unknown[];
  nextRows: PoolStandingRow[];
  teamKey: string;
}): StandingsMove | null {
  if (params.previousPoolKey !== params.poolKey) return null;
  const before = params.previousRows.find(
    (row) => (row as Record<string, unknown> | null)?.key === params.teamKey,
  );
  const after = params.nextRows.find((row) => row.key === params.teamKey);
  if (!before || !after) return null;
  const from = countOf(before, "rank");
  const to = after.rank;
  const rank = from > 0 && to > 0 && from !== to ? { from, to } : null;
  const results = newResultsOf(before, after);
  return rank || results ? { rank, results } : null;
}

/** Clé d'une équipe dans la carte des audiences. */
export function audienceKey(team: { clubId: string; teamId: string }): string {
  return `${team.clubId}/${team.teamId}`;
}

/**
 * Regroupe les changements en **une** notification par personne et par poule
 * (un match fait bouger plusieurs équipes). Une équipe fédérale liée à deux
 * équipes de l'app n'est citée qu'une fois.
 */
export function planStandingsNotices(params: {
  changes: StandingsChange[];
  audiences: Map<string, StandingsAudience>;
  uidPrefs: Map<string, NotificationPreferences>;
}): StandingsNotice[] {
  const prefsOf = (uid: string) =>
    params.uidPrefs.get(uid) ?? DEFAULT_NOTIFICATION_PREFERENCES;
  /** `poule + uid` → équipes à annoncer, celles qu'il suit en premier. */
  const byPerson = new Map<
    string,
    { uid: string; followed: StandingsChange[]; club: StandingsChange[] }
  >();
  for (const change of params.changes) {
    const audience = params.audiences.get(audienceKey(change));
    if (!audience) continue;
    const followers = new Set(
      audience.followerUids.filter((uid) => prefsOf(uid).standings),
    );
    const admins = audience.adminUids.filter(
      (uid) => !followers.has(uid) && prefsOf(uid).standingsClub,
    );
    for (const uid of new Set([...followers, ...admins])) {
      const key = JSON.stringify([change.poolKey, uid]);
      const person = byPerson.get(key) ?? { uid, followed: [], club: [] };
      (followers.has(uid) ? person.followed : person.club).push(change);
      byPerson.set(key, person);
    }
  }

  const notices = new Map<string, StandingsNotice>();
  for (const { uid, followed, club } of byPerson.values()) {
    const seen = new Set<string>();
    const changes = [...followed, ...club].filter((change) => {
      if (seen.has(change.teamKey)) return false;
      seen.add(change.teamKey);
      return true;
    });
    const preferenceKey = followed.length > 0 ? "standings" : "standingsClub";
    const key = JSON.stringify([
      preferenceKey,
      changes[0].poolKey,
      changes.map(audienceKey),
    ]);
    const notice = notices.get(key);
    if (notice) notice.uids.push(uid);
    else notices.set(key, { uids: [uid], preferenceKey, changes });
  }
  return [...notices.values()];
}

/** Joueurs, coachs, parents et admins à prévenir pour une équipe. */
async function loadAudience(
  directory: ClubDirectory,
  teamId: string,
): Promise<StandingsAudience> {
  const team = (await directory.team(teamId)) ?? {};
  const playerIds = uniq(stringArray(team.playerIds));
  const memberIds = uniq([...playerIds, ...stringArray(team.coachIds)]);
  const [accounts, guardians, club] = await Promise.all([
    Promise.all(memberIds.map((id) => directory.memberAccountUid(id))),
    Promise.all(playerIds.map((id) => directory.activeGuardianUids(id))),
    directory.clubData(),
  ]);
  return {
    followerUids: uniq([
      ...accounts.filter((uid): uid is string => Boolean(uid)),
      ...guardians.flat(),
    ]),
    adminUids: uniq(stringArray(club?.adminIds)),
  };
}

/** Page du portail ouverte au clic : la poule de l'équipe annoncée. */
export function standingsWebPath(
  preferenceKey: StandingsNotice["preferenceKey"],
  team: { clubId: string; teamId: string },
): string {
  const page = preferenceKey === "standings" ? "/standings" : "/club-standings";
  return (
    `${page}?clubId=${encodeURIComponent(team.clubId)}` +
    `&teamId=${encodeURIComponent(team.teamId)}`
  );
}

async function sendNotice(firestore: Firestore, notice: StandingsNotice): Promise<void> {
  const [first] = notice.changes;
  await sendPushToUids({
    firestore,
    uids: notice.uids,
    payload: {
      ...standingsChangeCopy(notice.changes),
      preferenceKey: notice.preferenceKey,
      data: buildPushData({
        type: "standings_changed",
        clubId: first.clubId,
        deepLink: standingsDeepLink(first.clubId, first.teamId),
        webPath: standingsWebPath(notice.preferenceKey, first),
        preferenceKey: notice.preferenceKey,
        extra: {
          teamId: first.teamId,
          poolId: createHash("sha256").update(first.poolKey).digest("hex").slice(0, 16),
        },
      }),
    },
  });
}

/**
 * Notifie les évolutions au classement d'une même synchro. Le classement est
 * déjà enregistré, rien ne sera renvoyé : l'échec d'une équipe ou d'un envoi
 * est journalisé et n'empêche pas les autres.
 */
export async function notifyStandingsChanges(
  firestore: Firestore,
  changes: StandingsChange[],
): Promise<void> {
  if (changes.length === 0) return;
  try {
    const directories = new Map<string, ClubDirectory>();
    const audiences = new Map<string, StandingsAudience>();
    for (const change of changes) {
      const directory =
        directories.get(change.clubId) ?? new ClubDirectory(firestore, change.clubId);
      directories.set(change.clubId, directory);
      try {
        audiences.set(
          audienceKey(change),
          await loadAudience(directory, change.teamId),
        );
      } catch (error) {
        // Le répertoire garde les lectures ratées en cache : on repart à neuf.
        directories.delete(change.clubId);
        console.error("notifyStandingsChanges: destinataires illisibles", { change, error });
      }
    }
    const uids = uniq(
      [...audiences.values()].flatMap((audience) => [
        ...audience.followerUids,
        ...audience.adminUids,
      ]),
    );
    const uidPrefs = await loadPreferences(firestore, uids);
    for (const notice of planStandingsNotices({ changes, audiences, uidPrefs })) {
      try {
        await sendNotice(firestore, notice);
      } catch (error) {
        console.error("notifyStandingsChanges: envoi échoué", {
          changes: notice.changes,
          error,
        });
      }
    }
  } catch (error) {
    console.error("notifyStandingsChanges: échec", { changes, error });
  }
}

/**
 * Notifie [own] avec les évolutions que [syncSiblings] trouve en moins de
 * [waitMs] ; les suivantes partent à part. Un échec ou une lenteur des
 * équipes sœurs ne retient donc jamais l'annonce de [own].
 */
export async function notifyWithSiblings(params: {
  own: StandingsChange;
  waitMs: number;
  syncSiblings: (onChange: (change: StandingsChange) => void) => Promise<void>;
  notify: (changes: StandingsChange[]) => Promise<void>;
}): Promise<void> {
  const found: StandingsChange[] = [params.own];
  const siblings = params
    .syncSiblings((change) => found.push(change))
    .catch((error) => {
      console.error("notifyWithSiblings: équipes de la poule non synchronisées", { error });
    });
  let timer: NodeJS.Timeout | undefined;
  const timeout = new Promise<void>((resolve) => {
    timer = setTimeout(resolve, Math.max(0, params.waitMs));
  });
  await Promise.race([siblings, timeout]);
  clearTimeout(timer);
  await params.notify(found.splice(0));
  await siblings;
  if (found.length > 0) await params.notify(found);
}
