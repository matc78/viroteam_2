import * as admin from "firebase-admin";
import type { DocumentReference } from "firebase-admin/firestore";
import { db } from "../db";
import { stringArray, uniq } from "../common";
import { SILENT_WRITE_FIELD } from "../notifications/silentWrite";
import { isVenueEnrichment } from "./ffvbMatchSheet";
import type { PoolCache } from "./ffvbFetch";
import type { PoolMatch } from "./federationTypes";
import { poolKeyOf, standingsMoveOf, type StandingsChange } from "./standingsNotices";
import { providerById, type FederationLinkBase, type FederationProvider } from "./providers";
import {
  applyRankMovement,
  describeFederationPatch,
  emptyOverwriteError,
  importConvocation,
  isImportedFederationEvent,
  isScoreOnlyPatch,
  mergePoolMatches,
  planTeamSync,
  summarizeFederationChanges,
  type ExistingFederationEvent,
  type FederationEventFields,
  type TeamMatchScore,
  weekIdOf,
} from "./federationSyncUtils";
import {
  PlanningNoticeKinds,
  federationPatchToFirestore,
  humanizeFederationChanges,
  markNoticePushed,
  patchToNoticePending,
  pushRestoreOffer,
  resolveRestoreNotices,
  restoreOfferRecipients,
  teamCoachMemberIds,
  upsertPlanningNotice,
} from "./planningNotices";
import { parisDateId } from "../notifications/deepLinks";

/** Sous-collection `teams/{teamId}/federation` (docs `standings` et `matches`). */
export const FEDERATION_SUBCOLLECTION = "federation";
export const STANDINGS_DOC = "standings";
export const MATCHES_DOC = "matches";

const BATCH_LIMIT = 400;

/** Bilan d'une synchro d'équipe. */
export type TeamSyncReport = {
  created: number;
  updated: number;
  unchanged: number;
  missing: number;
};

/** Bilan et évolution au classement (à notifier par l'appelant). */
export type TeamSyncResult = TeamSyncReport & {
  standingsChange: StandingsChange | null;
};

/**
 * Lit le lien fédé d'une équipe : fournisseur, référence de poule (propre au
 * fournisseur) et champs communs. `null` si absent ou incomplet.
 * `excludedMemberIds` : joueurs non convoqués par défaut sur les matchs créés.
 */
export function readFederationLink(
  team: Record<string, unknown>,
): { provider: FederationProvider<unknown>; ref: unknown; link: FederationLinkBase } | null {
  const raw = team.federation as Record<string, unknown> | undefined;
  if (!raw) return null;
  const provider = providerById(raw.provider);
  if (!provider) return null;
  const ref = provider.readRef(raw);
  const teamKey = typeof raw.teamKey === "string" ? raw.teamKey : "";
  if (!ref || !teamKey) return null;
  return {
    provider,
    ref,
    link: {
      provider: provider.id,
      teamKey,
      teamName: typeof raw.teamName === "string" ? raw.teamName : "",
      linkedBy: typeof raw.linkedBy === "string" ? raw.linkedBy : null,
      excludedMemberIds: stringArray(raw.excludedMemberIds),
    },
  };
}

function utcMidnight(dateIso: string): admin.firestore.Timestamp {
  const [year, month, day] = dateIso.split("-").map(Number);
  return admin.firestore.Timestamp.fromDate(new Date(Date.UTC(year, month - 1, day)));
}

function readScore(raw: unknown): TeamMatchScore | null {
  if (!raw || typeof raw !== "object") return null;
  const score = raw as Record<string, unknown>;
  if (typeof score.us !== "number" || typeof score.them !== "number") return null;
  const result: TeamMatchScore = {
    us: score.us,
    them: score.them,
    sets: stringArray(score.sets),
  };
  if (score.forfeit === "us" || score.forfeit === "them") result.forfeit = score.forfeit;
  return result;
}

function stringOrNull(value: unknown): string | null {
  return typeof value === "string" && value.length > 0 ? value : null;
}

function newEventData(params: {
  provider: FederationProvider<unknown>;
  fields: FederationEventFields;
  matchCode: string;
  teamId: string;
  teamName: string;
  teamMemberIds: string[];
  excludedMemberIds: string[];
  creatorId: string | null;
}): Record<string, unknown> {
  const { fields } = params;
  const data: Record<string, unknown> = {
    type: "match",
    title: params.teamName,
    location: fields.location ?? "",
    teamIds: [params.teamId],
    allTeams: false,
    date: utcMidnight(fields.dateIso),
    dateId: fields.dateId,
    matchVenue: fields.matchVenue,
    teamMemberIds: params.teamMemberIds,
    rsvp: {},
    creatorId: params.creatorId,
    canceled: false,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    source: params.provider.id,
    externalMatchId: params.matchCode,
    opponentName: fields.opponentName,
  };
  if (params.excludedMemberIds.length > 0) {
    data.excludedMemberIds = params.excludedMemberIds;
  }
  if (fields.startTime) data.startTime = fields.startTime;
  if (fields.score) data.score = fields.score;
  return data;
}

async function commitInBatches(
  writes: { ref: DocumentReference; data: Record<string, unknown>; create: boolean }[],
): Promise<void> {
  const firestore = db();
  for (let start = 0; start < writes.length; start += BATCH_LIMIT) {
    const batch = firestore.batch();
    for (const write of writes.slice(start, start + BATCH_LIMIT)) {
      if (write.create) batch.set(write.ref, write.data);
      else batch.update(write.ref, write.data);
    }
    await batch.commit();
  }
}

/**
 * Synchronise une équipe liée à une poule fédérale (FFVB, FFHandball) :
 * matchs → événements (`{fournisseur}_{teamId}_{code}`), classement et matchs de la poule →
 * `teams/{teamId}/federation/*`, puis `federation.lastSync*`.
 *
 * `silent` (première liaison) pose `silentWriteAt` : aucune notification.
 * Sinon, le trigger d'événement existant notifie les reports et les
 * changements de salle / domicile-extérieur. Tout match créé (liaison ou
 * synchro suivante) reprend les convoqués par défaut du lien
 * (`federation.excludedMemberIds`) ; un match existant garde ses
 * convocations. En cas d'échec, l'équipe passe en `lastSyncStatus: "error"`
 * et l'erreur est relancée.
 */
export async function syncTeamFederation(params: {
  clubId: string;
  teamId: string;
  silent: boolean;
  cache: PoolCache;
}): Promise<TeamSyncResult> {
  const firestore = db();
  const clubRef = firestore.collection("clubs").doc(params.clubId);
  const teamRef = clubRef.collection("teams").doc(params.teamId);
  const timestamp = admin.firestore.FieldValue.serverTimestamp();

  const teamSnap = await teamRef.get();
  const team = teamSnap.data() ?? {};
  const found = readFederationLink(team);
  if (!found) throw new Error("Équipe sans lien fédération");
  const { provider, ref, link } = found;

  try {
    // Garde avant toute lecture coûteuse (poule en cache : pas de requête de plus).
    const poolOverview = await provider.fetchPool(ref, params.cache);
    const teamInPool =
      poolOverview.standings.some((row) => row.key === link.teamKey) ||
      (poolOverview.teams ?? []).some((poolTeam) => poolTeam.key === link.teamKey) ||
      poolOverview.matches.some(
        (m) => m.homeKey === link.teamKey || m.awayKey === link.teamKey,
      );
    if (!teamInPool) throw new Error(`Équipe « ${link.teamName} » absente de la poule`);

    const federationRef = teamRef.collection(FEDERATION_SUBCOLLECTION);
    const previousMatchesSnap = await federationRef.doc(MATCHES_DOC).get();
    const previousMatches = (previousMatchesSnap.data()?.matches ?? []) as PoolMatch[];
    const previousVenues = new Map(
      previousMatches.map((match) => [match.code, match.venue ?? null]),
    );
    const pool = await provider.fetchSyncData({
      ref,
      raw: (team.federation ?? {}) as Record<string, unknown>,
      teamKey: link.teamKey,
      cache: params.cache,
      previousVenues,
    });
    const matches = pool.matches;
    const previousStandings = (await federationRef.doc(STANDINGS_DOC).get()).data() ?? {};
    const previousRows = Array.isArray(previousStandings.rows)
      ? (previousStandings.rows as unknown[])
      : [];
    if (!params.silent) {
      const refusal = emptyOverwriteError({
        previousMatches: previousMatches.length,
        nextMatches: matches.length,
        previousStandings: previousRows.length,
        nextStandings: pool.standings.length,
      });
      if (refusal) throw new Error(refusal);
    }
    // Liaison (silencieuse) : nouvelle poule, pas de flèches héritées.
    // Même règle si une liaison ratée a laissé le classement de l'ancienne poule.
    const poolKey = poolKeyOf(team);
    const previousPoolKey = stringOrNull(previousStandings.poolKey);
    const newPool =
      params.silent || (previousPoolKey !== null && previousPoolKey !== poolKey);
    const standings = applyRankMovement({
      previousRows: newPool ? [] : previousRows,
      previousWeekId: stringOrNull(previousStandings.rankWeekId),
      nextRows: pool.standings,
      weekId: weekIdOf(parisDateId(new Date())),
    });

    const move = params.silent
      ? null
      : standingsMoveOf({
          previousPoolKey,
          poolKey,
          previousRows,
          nextRows: pool.standings,
          teamKey: link.teamKey,
        });

    const eventsSnap = await clubRef
      .collection("events")
      .where("teamIds", "array-contains", params.teamId)
      .get();
    const existing = new Map<string, ExistingFederationEvent>();
    const eventDataById = new Map<string, Record<string, unknown>>();
    for (const doc of eventsSnap.docs) {
      const data = doc.data();
      if (data.source !== provider.id) continue;
      eventDataById.set(doc.id, data);
      existing.set(doc.id, {
        dateId: stringOrNull(data.dateId),
        startTime: stringOrNull(data.startTime),
        matchVenue: stringOrNull(data.matchVenue),
        location: stringOrNull(data.location),
        opponentName: stringOrNull(data.opponentName),
        score: readScore(data.score),
        canceled: data.canceled === true,
        pendingFingerprint: stringOrNull(
          (data.federationPendingChange as Record<string, unknown> | undefined)
            ?.fingerprint,
        ),
      });
    }

    const plan = planTeamSync({
      provider: provider.id,
      teamId: params.teamId,
      teamKey: link.teamKey,
      matches,
      existing,
      // Liaison (silencieuse) = import complet, même après une ancienne liaison.
      previousMatches: params.silent ? [] : previousMatches,
      todayDateId: parisDateId(new Date()),
    });
    const teamName = typeof team.name === "string" ? team.name : link.teamName;
    const convocation = importConvocation({
      playerIds: uniq(stringArray(team.playerIds)),
      coachIds: uniq(stringArray(team.coachIds)),
      // Sparrings : jamais convoqués par défaut aux matchs.
      excludedPlayerIds: uniq([
        ...link.excludedMemberIds,
        ...stringArray(team.sparringIds),
      ]),
    });
    const silentStamp = { [SILENT_WRITE_FIELD]: timestamp };
    const eventsRef = clubRef.collection("events");

    const clearedIds = new Set(plan.clearedPendings);
    const updateWrites = plan.updates.map((update) => {
      const current = existing.get(update.eventId);
      const patchKeys = Object.keys(update.patch);
      const enrichmentOnly =
        patchKeys.length === 1 &&
        update.patch.location != null &&
        isVenueEnrichment(current?.location ?? null, update.patch.location);
      return {
        ref: eventsRef.doc(update.eventId),
        data: {
          ...federationPatchToFirestore(update.patch),
          // Proposition périmée effacée dans la même écriture (sans la rendre
          // silencieuse : la push « report » doit partir).
          ...(clearedIds.has(update.eventId)
            ? { federationPendingChange: admin.firestore.FieldValue.delete() }
            : {}),
          ...(params.silent || enrichmentOnly ? silentStamp : {}),
        },
        create: false,
        enrichmentOnly,
        update,
        current,
      };
    });

    // Proposition de rétablissement : jamais pendant une liaison silencieuse
    // (l'empreinte stockée bloquerait la notice à la synchro suivante).
    const pendingRestores = params.silent ? [] : plan.pendingRestores;
    const restoreWrites = pendingRestores.map((pending) => {
      const current = existing.get(pending.eventId);
      const summary = current
        ? summarizeFederationChanges(
            humanizeFederationChanges(
              describeFederationPatch(current, pending.patch),
            ),
          )
        : "Le match a changé côté fédération.";
      return {
        ref: eventsRef.doc(pending.eventId),
        data: {
          federationPendingChange: {
            patch: patchToNoticePending(pending.patch),
            summary,
            matchCode: pending.matchCode,
            fingerprint: pending.fingerprint,
            detectedAt: timestamp,
          },
        },
        create: false,
        pending,
        current,
        summary,
      };
    });

    // Proposition périmée (fédé revenue à l'état local, match déjà rétabli,
    // passé) sur un event sans autre écriture : effacement technique.
    const updatedIds = new Set(plan.updates.map((update) => update.eventId));
    const clearedWrites = plan.clearedPendings
      .filter((eventId) => !updatedIds.has(eventId))
      .map((eventId) => ({
        ref: eventsRef.doc(eventId),
        data: {
          federationPendingChange: admin.firestore.FieldValue.delete(),
          ...silentStamp,
        },
        create: false,
      }));

    // Notices (et push « rétablir ») AVANT les écritures d'events : si cette
    // étape échoue, l'empreinte n'est pas posée et la synchro suivante
    // recommence (notice idempotente, push tant que `pushedAt` manque).
    if (!params.silent) {
      const coachIds = await teamCoachMemberIds(
        firestore,
        params.clubId,
        params.teamId,
      );
      for (const write of updateWrites) {
        if (write.enrichmentOnly || !write.current) continue;
        // Score seul : ni push ni notice (le résultat se lit sur le match).
        if (isScoreOnlyPatch(write.update.patch)) continue;
        const eventData = eventDataById.get(write.update.eventId) ?? {};
        await upsertPlanningNotice({
          firestore,
          clubId: params.clubId,
          teamId: params.teamId,
          eventId: write.update.eventId,
          matchCode: write.update.matchCode,
          kind: PlanningNoticeKinds.applied,
          current: write.current,
          patch: write.update.patch,
          recipientMemberIds: uniq([
            ...coachIds,
            ...stringArray(eventData.teamMemberIds),
          ]),
          opponentName: write.current.opponentName,
        });
      }
      const restoreRecipients =
        restoreWrites.length > 0
          ? await restoreOfferRecipients(firestore, params.clubId, params.teamId)
          : [];
      for (const write of restoreWrites) {
        if (!write.current) continue;
        const { noticeId, summary, needsPush } = await upsertPlanningNotice({
          firestore,
          clubId: params.clubId,
          teamId: params.teamId,
          eventId: write.pending.eventId,
          matchCode: write.pending.matchCode,
          kind: PlanningNoticeKinds.restore,
          current: write.current,
          patch: write.pending.patch,
          recipientMemberIds: restoreRecipients,
          opponentName: write.current.opponentName,
        });
        // La nouvelle proposition remplace les anciennes du même match.
        await resolveRestoreNotices({
          firestore,
          clubId: params.clubId,
          eventId: write.pending.eventId,
          exceptNoticeId: noticeId,
        });
        // Une push par émission de notice, jamais à chaque synchro.
        if (!needsPush) continue;
        await pushRestoreOffer({
          firestore,
          clubId: params.clubId,
          eventId: write.pending.eventId,
          eventData: eventDataById.get(write.pending.eventId) ?? {},
          recipientUids: restoreRecipients,
          summary,
        });
        await markNoticePushed({ firestore, clubId: params.clubId, noticeId });
      }
    }

    await commitInBatches([
      ...plan.creates.map((create) => ({
        ref: eventsRef.doc(create.eventId),
        data: {
          ...newEventData({
            provider,
            fields: create.fields,
            matchCode: create.matchCode,
            teamId: params.teamId,
            teamName,
            teamMemberIds: convocation.teamMemberIds,
            excludedMemberIds: convocation.excludedMemberIds,
            creatorId: link.linkedBy,
          }),
          ...(params.silent ? silentStamp : {}),
        },
        create: true,
      })),
      ...updateWrites.map(({ ref, data, create }) => ({ ref, data, create })),
      ...restoreWrites.map(({ ref, data, create }) => ({ ref, data, create })),
      ...clearedWrites,
    ]);

    for (const eventId of plan.clearedPendings) {
      await resolveRestoreNotices({
        firestore,
        clubId: params.clubId,
        eventId,
      });
    }

    await Promise.all([
      federationRef.doc(STANDINGS_DOC).set({
        provider: provider.id,
        poolLabel: pool.poolLabel,
        teamKey: link.teamKey,
        poolKey,
        rows: standings.rows,
        rankWeekId: standings.rankWeekId,
        // Date du gel de la référence : le « +n » de points dure 7 jours.
        rankFrozenAt: standings.frozen
          ? timestamp
          : newPool
            ? null
            : (previousStandings.rankFrozenAt ?? null),
        fetchedAt: timestamp,
      }),
      federationRef.doc(MATCHES_DOC).set({
        provider: provider.id,
        teamKey: link.teamKey,
        matches: mergePoolMatches(matches, previousMatches),
        fetchedAt: timestamp,
      }),
    ]);
    await teamRef.update({
      "federation.poolLabel": pool.poolLabel,
      "federation.lastSyncAt": timestamp,
      "federation.lastSyncStatus": "ok",
      "federation.lastSyncError": admin.firestore.FieldValue.delete(),
    });

    if (plan.missing.length > 0) {
      console.warn("syncTeamFederation: matchs disparus de la poule", {
        clubId: params.clubId,
        teamId: params.teamId,
        missing: plan.missing,
      });
    }
    return {
      created: plan.creates.length,
      updated: plan.updates.length,
      unchanged: plan.unchanged,
      missing: plan.missing.length,
      standingsChange: move && {
        clubId: params.clubId,
        teamId: params.teamId,
        teamName,
        teamKey: link.teamKey,
        poolKey,
        ...move,
      },
    };
  } catch (error) {
    console.error("syncTeamFederation: échec", {
      clubId: params.clubId,
      teamId: params.teamId,
      error,
    });
    await teamRef
      .update({
        "federation.lastSyncAt": timestamp,
        "federation.lastSyncStatus": "error",
        "federation.lastSyncError": error instanceof Error ? error.message : String(error),
      })
      .catch(() => undefined);
    throw error;
  }
}

/**
 * Supprime les événements importés par la synchro fédérale d'une équipe
 * (lien erroné, poule abandonnée). Les matchs saisis à la main sont gardés ;
 * une suppression ne notifie personne. Retourne le nombre d'événements supprimés.
 */
export async function deleteImportedFederationEvents(params: {
  clubId: string;
  teamId: string;
}): Promise<number> {
  const firestore = db();
  const eventsSnap = await firestore
    .collection("clubs")
    .doc(params.clubId)
    .collection("events")
    .where("teamIds", "array-contains", params.teamId)
    .get();
  // Filtre en mémoire : même requête que la synchro, sans index composite.
  const refs = eventsSnap.docs
    .filter((doc) => isImportedFederationEvent(doc.id, doc.get("source"), params.teamId))
    .map((doc) => doc.ref);
  for (let start = 0; start < refs.length; start += BATCH_LIMIT) {
    const batch = firestore.batch();
    for (const ref of refs.slice(start, start + BATCH_LIMIT)) batch.delete(ref);
    await batch.commit();
  }
  return refs.length;
}
