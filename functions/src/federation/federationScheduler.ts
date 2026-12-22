import type { QueryDocumentSnapshot } from "firebase-admin/firestore";
import { onSchedule } from "firebase-functions/v2/scheduler";
import { db, runWithDatabase, type FirestoreDatabaseId } from "../db";
import { parisDateParts } from "../notifications/deepLinks";
import type { PoolCache } from "./ffvbFetch";
import { FEDERATION_PROVIDER_IDS, type PoolMatch } from "./federationTypes";
import {
  FEDERATION_SUBCOLLECTION,
  MATCHES_DOC,
  syncTeamFederation,
} from "./federationSync";
import { poolHasMatchInProgress } from "./federationSyncUtils";
import {
  notifyStandingsChanges,
  poolKeyOf,
  type StandingsChange,
} from "./standingsNotices";

const REGION = "europe-west1";

/**
 * Vrai si une des équipes de la poule a un match en cours : chacune ne
 * connaît parfois que ses propres matchs (hand). Une lecture ratée ne bloque
 * pas les autres poules.
 */
async function anyMatchInProgress(
  teams: QueryDocumentSnapshot[],
  todayIso: string,
  nowTime: string,
): Promise<boolean> {
  try {
    const snaps = await Promise.all(
      teams.map((team) =>
        team.ref.collection(FEDERATION_SUBCOLLECTION).doc(MATCHES_DOC).get(),
      ),
    );
    return snaps.some((snap) =>
      poolHasMatchInProgress(
        (snap.data()?.matches ?? []) as PoolMatch[],
        todayIso,
        nowTime,
      ),
    );
  } catch (error) {
    console.error("syncFederationTeams: lecture des matchs échouée", { error });
    return false;
  }
}

/**
 * Synchronise les équipes liées à une poule fédérale (une requête par poule
 * grâce au cache partagé, dont les clés sont préfixées par fournisseur). Un
 * échec d'équipe n'arrête pas les autres. [onlyMatchInProgress] : ne garde
 * que les équipes dont la poule a un match en cours aujourd'hui (synchro
 * « jour de match »).
 */
export async function syncAllFederationTeams(
  options: { onlyMatchInProgress?: boolean } = {},
): Promise<{ ok: number; failed: number; skipped: number }> {
  const snap = await db()
    .collectionGroup("teams")
    .where("federation.provider", "in", [...FEDERATION_PROVIDER_IDS])
    .get();
  const now = parisDateParts(new Date());
  const pad = (value: number) => String(value).padStart(2, "0");
  const todayIso = `${now.year}-${pad(now.month)}-${pad(now.day)}`;
  const nowTime = `${pad(now.hour)}:${pad(now.minute)}`;
  const cache: PoolCache = new Map();
  let ok = 0;
  let failed = 0;
  let skipped = 0;
  // Une poule à la fois : un match fait bouger plusieurs équipes, une seule
  // notification par personne les annonce ensemble.
  const pools = new Map<string, QueryDocumentSnapshot[]>();
  for (const doc of snap.docs) {
    const key = poolKeyOf(doc.data());
    pools.set(key, [...(pools.get(key) ?? []), doc]);
  }
  for (const teams of pools.values()) {
    if (
      options.onlyMatchInProgress &&
      !(await anyMatchInProgress(teams, todayIso, nowTime))
    ) {
      skipped += teams.length;
      continue;
    }
    const changes: StandingsChange[] = [];
    for (const team of teams) {
      const clubId = team.ref.parent.parent?.id;
      if (!clubId) continue;
      try {
        const { standingsChange } = await syncTeamFederation({
          clubId,
          teamId: team.id,
          silent: false,
          cache,
        });
        if (standingsChange) changes.push(standingsChange);
        ok += 1;
      } catch {
        failed += 1; // déjà journalisé + `lastSyncStatus: "error"` sur l'équipe
      }
    }
    await notifyStandingsChanges(db(), changes);
  }
  console.log("syncFederationTeams", { ...options, ok, failed, skipped });
  return { ok, failed, skipped };
}

function defineFederationSyncSchedule(databaseId: FirestoreDatabaseId) {
  return onSchedule(
    {
      // Tous les 2 jours à 9h : les changements de calendrier sont rares, la
      // synchro reste discrète pour le site de la fédération. Pas plus tôt :
      // elle envoie des notifications.
      schedule: "0 9 */2 * *",
      timeZone: "Europe/Paris",
      region: REGION,
      timeoutSeconds: 540,
    },
    async () => {
      await runWithDatabase(databaseId, () => syncAllFederationTeams());
    },
  );
}

function defineFederationMatchDaySchedule(databaseId: FirestoreDatabaseId) {
  return onSchedule(
    {
      // Jour de match (week-end surtout) : toutes les 10 min de 10h à minuit,
      // seulement pour les poules dont un match a commencé sans score publié.
      // Le classement suit la saisie des scores ; aucune requête fédé sinon.
      schedule: "*/10 10-23 * * *",
      timeZone: "Europe/Paris",
      region: REGION,
      timeoutSeconds: 540,
    },
    async () => {
      await runWithDatabase(databaseId, () =>
        syncAllFederationTeams({ onlyMatchInProgress: true }),
      );
    },
  );
}

export const syncFederationTeams = defineFederationSyncSchedule("v2-prod");
export const syncFederationTeamsDev = defineFederationSyncSchedule("v2-dev");
export const syncFederationMatchDay = defineFederationMatchDaySchedule("v2-prod");
export const syncFederationMatchDayDev = defineFederationMatchDaySchedule("v2-dev");
