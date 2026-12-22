import * as admin from "firebase-admin";
import { HttpsError, type CallableRequest } from "firebase-functions/v2/https";
import { requireString, requireUid, stringArray, uniq } from "../common";
import { isSafeMemberMapKey } from "../eventRsvpUtils";
import { db, defineDualCallable } from "../db";
import { assertPermissionOrTeamCoach } from "../permissions";
import { FederationFetchError, type PoolCache } from "./ffvbFetch";
import type { PoolData } from "./federationTypes";
import {
  federationLinkError,
  isLinkComplete,
  providerForUrl,
  type FederationProvider,
} from "./providers";
import {
  FEDERATION_SUBCOLLECTION,
  MATCHES_DOC,
  STANDINGS_DOC,
  deleteImportedFederationEvents,
  readFederationLink,
  syncTeamFederation,
  type TeamSyncReport,
  type TeamSyncResult,
} from "./federationSync";
import {
  notifyStandingsChanges,
  notifyWithSiblings,
  type StandingsChange,
} from "./standingsNotices";
import { poolTeams } from "./federationSyncUtils";

/** Délai minimal entre deux actualisations manuelles d'une équipe. */
const MANUAL_REFRESH_COOLDOWN_MS = 10 * 60 * 1000;

/**
 * Temps laissé, depuis le début d'une actualisation (120 s au plus), aux
 * autres équipes de la poule avant d'envoyer la notification.
 */
const SIBLINGS_DEADLINE_MS = 60 * 1000;

const INVALID_LINK_MESSAGE =
  "Ce lien n'est pas une page de poule reconnue (FFVB ou FFHandball)";

type TeamArgs = { clubId: string; teamId: string };

function teamArgs(request: CallableRequest): TeamArgs {
  const data = (request.data ?? {}) as Record<string, unknown>;
  return {
    clubId: requireString(data.clubId, "clubId"),
    teamId: requireString(data.teamId, "teamId"),
  };
}

/** Droit `manageTeams`, ou coach de l'équipe. */
async function assertCanManageFederation(uid: string, args: TeamArgs): Promise<void> {
  await assertPermissionOrTeamCoach({
    clubId: args.clubId,
    uid,
    permission: "manageTeams",
    teamIds: [args.teamId],
    message: "Réservé aux coachs de cette équipe et aux gestionnaires d'équipes",
  });
}

/**
 * Fournisseur et référence de poule du lien de la requête. Refuse un lien
 * inconnu, ou une poule dont le sport ne correspond pas à celui du club.
 */
async function providerFromRequest(
  request: CallableRequest,
  args: TeamArgs,
): Promise<{ provider: FederationProvider<unknown>; ref: unknown }> {
  const found = providerForUrl((request.data as Record<string, unknown> | undefined)?.url);
  if (!found) throw new HttpsError("invalid-argument", INVALID_LINK_MESSAGE);
  const clubSnap = await db().collection("clubs").doc(args.clubId).get();
  const message = federationLinkError(found.provider, clubSnap.data()?.sport);
  if (message) throw new HttpsError("invalid-argument", message);
  return found;
}

async function loadPool(
  cache: PoolCache,
  provider: FederationProvider<unknown>,
  ref: unknown,
): Promise<PoolData> {
  try {
    return await provider.fetchPool(ref, cache);
  } catch (error) {
    console.error("federation: lecture de la poule échouée", { provider: provider.id, ref, error });
    if (error instanceof FederationFetchError) {
      throw new HttpsError(
        "not-found",
        `Poule introuvable sur le site ${provider.label} : vérifie le lien`,
      );
    }
    throw new HttpsError(
      "unavailable",
      `Le site ${provider.label} ne répond pas, réessaie dans un moment`,
    );
  }
}

async function runSync(
  args: TeamArgs,
  silent: boolean,
  cache: PoolCache,
  provider: FederationProvider<unknown>,
): Promise<TeamSyncResult> {
  try {
    return await syncTeamFederation({ ...args, silent, cache });
  } catch (error) {
    throw new HttpsError(
      "unavailable",
      `Synchro ${provider.label} impossible pour l'instant, réessaie dans un moment`,
      { reason: error instanceof Error ? error.message : String(error) },
    );
  }
}

/** Bilan renvoyé au client (sans l'évolution au classement). */
function reportOf({ created, updated, unchanged, missing }: TeamSyncResult): TeamSyncReport {
  return { created, updated, unchanged, missing };
}

/**
 * Synchronise les autres équipes du club liées à la même poule et signale
 * leurs évolutions : le même match les a peut-être fait bouger, une seule
 * notification doit l'annoncer. Aucune synchro ne démarre après [deadlineMs] :
 * les équipes restantes suivront à la synchro planifiée.
 */
async function syncPoolSiblings(
  args: TeamArgs,
  poolUrl: unknown,
  cache: PoolCache,
  deadlineMs: number,
  onChange: (change: StandingsChange) => void,
): Promise<void> {
  if (typeof poolUrl !== "string" || !poolUrl) return;
  const snap = await teamRef(args).parent.where("federation.url", "==", poolUrl).get();
  for (const doc of snap.docs) {
    if (doc.id === args.teamId) continue;
    if (Date.now() >= deadlineMs) return;
    try {
      const { standingsChange } = await syncTeamFederation({
        clubId: args.clubId,
        teamId: doc.id,
        silent: false,
        cache,
      });
      if (standingsChange) onChange(standingsChange);
    } catch {
      // déjà journalisé + `lastSyncStatus: "error"` sur l'équipe
    }
  }
}

function teamRef(args: TeamArgs) {
  return db().collection("clubs").doc(args.clubId).collection("teams").doc(args.teamId);
}

async function assertTeamExists(args: TeamArgs): Promise<Record<string, unknown>> {
  const snap = await teamRef(args).get();
  if (!snap.exists) throw new HttpsError("not-found", "Équipe introuvable");
  return snap.data() ?? {};
}

/**
 * Vérifie un lien de poule (FFVB, FFHandball) et retourne la poule et ses
 * équipes (pour que le coach choisisse la sienne). Rien n'est écrit ; les
 * identifiants externes des équipes ne sortent pas du serveur.
 */
async function handlePreviewFederationLink(request: CallableRequest) {
  const uid = requireUid(request);
  const args = teamArgs(request);
  await assertCanManageFederation(uid, args);
  const { provider, ref } = await providerFromRequest(request, args);
  const pool = await loadPool(new Map(), provider, ref);
  return {
    poolLabel: pool.poolLabel,
    teams: poolTeams(pool).map(({ key, name }) => ({ key, name })),
  };
}

/**
 * Lie l'équipe à une poule fédérale et importe toute la saison en silence
 * (aucune notification à l'import). `excludedMemberIds` : joueurs du roster
 * non convoqués par défaut, mémorisés sur le lien : appliqués aux matchs
 * importés et à ceux ajoutés par les synchros suivantes (modifiable ensuite
 * match par match depuis le planning).
 */
async function handleLinkTeamFederation(request: CallableRequest) {
  const uid = requireUid(request);
  const args = teamArgs(request);
  await assertCanManageFederation(uid, args);
  await assertTeamExists(args);
  const { provider, ref } = await providerFromRequest(request, args);
  const teamKey = requireString(
    (request.data as Record<string, unknown>).teamKey,
    "teamKey",
  );
  const excludedPlayerIds = uniq(
    stringArray((request.data as Record<string, unknown>).excludedMemberIds),
  );
  // Ids utilisés comme clés de map (`rsvp.{id}`) : pas de « . » ni « / ».
  if (!excludedPlayerIds.every(isSafeMemberMapKey)) {
    throw new HttpsError("invalid-argument", "Identifiant de membre invalide");
  }

  const cache: PoolCache = new Map();
  const pool = await loadPool(cache, provider, ref);
  const picked = poolTeams(pool).find((team) => team.key === teamKey);
  if (!picked) {
    throw new HttpsError("invalid-argument", "Cette équipe ne fait pas partie de la poule");
  }

  if (!isLinkComplete(provider, ref, picked)) {
    throw new HttpsError(
      "failed-precondition",
      `Cette équipe n'est pas lisible sur le site ${provider.label} : réessaie plus tard ou choisis une autre poule`,
    );
  }

  await teamRef(args).update({
    federation: {
      provider: provider.id,
      url: provider.canonicalUrl(ref),
      poolLabel: pool.poolLabel,
      teamKey: picked.key,
      teamName: picked.name,
      linkedBy: uid,
      linkedAt: admin.firestore.FieldValue.serverTimestamp(),
      excludedMemberIds: excludedPlayerIds,
      ...provider.linkFields(ref, picked),
    },
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });
  return reportOf(await runSync(args, true, cache, provider));
}

/**
 * Délie l'équipe : supprime le lien et les données de poule. Les matchs
 * importés sont gardés, sauf `deleteImportedMatches: true` (lien erroné).
 */
async function handleUnlinkTeamFederation(request: CallableRequest) {
  const uid = requireUid(request);
  const args = teamArgs(request);
  await assertCanManageFederation(uid, args);
  await assertTeamExists(args);
  const federationRef = teamRef(args).collection(FEDERATION_SUBCOLLECTION);
  const batch = db().batch();
  batch.update(teamRef(args), {
    federation: admin.firestore.FieldValue.delete(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });
  batch.delete(federationRef.doc(STANDINGS_DOC));
  batch.delete(federationRef.doc(MATCHES_DOC));
  await batch.commit();
  // Après le délien : la synchro planifiée ne peut plus recréer ces matchs.
  const deleteMatches = (request.data as Record<string, unknown> | undefined)
    ?.deleteImportedMatches === true;
  const deletedMatches = deleteMatches
    ? await deleteImportedFederationEvents(args)
    : 0;
  return { ok: true, deletedMatches };
}

/**
 * Actualise maintenant (notifie les changements comme la synchro planifiée).
 * Une actualisation manuelle par équipe toutes les 10 minutes.
 */
async function handleRefreshTeamFederation(request: CallableRequest) {
  const siblingsDeadline = Date.now() + SIBLINGS_DEADLINE_MS;
  const uid = requireUid(request);
  const args = teamArgs(request);
  await assertCanManageFederation(uid, args);
  const team = await assertTeamExists(args);
  const found = readFederationLink(team);
  if (!found) {
    throw new HttpsError("failed-precondition", "Aucun lien fédération sur cette équipe");
  }
  const federation = team.federation as Record<string, unknown>;
  const lastManual = federation.lastManualSyncAt as admin.firestore.Timestamp | undefined;
  if (lastManual && Date.now() - lastManual.toMillis() < MANUAL_REFRESH_COOLDOWN_MS) {
    throw new HttpsError("resource-exhausted", "Déjà actualisé il y a peu, réessaie dans quelques minutes");
  }
  await teamRef(args).update({
    "federation.lastManualSyncAt": admin.firestore.FieldValue.serverTimestamp(),
  });
  const cache: PoolCache = new Map();
  const result = await runSync(args, false, cache, found.provider);
  if (result.standingsChange) {
    await notifyWithSiblings({
      own: result.standingsChange,
      waitMs: siblingsDeadline - Date.now(),
      syncSiblings: (onChange) =>
        syncPoolSiblings(args, federation.url, cache, siblingsDeadline, onChange),
      notify: (changes) => notifyStandingsChanges(db(), changes),
    });
  }
  return reportOf(result);
}

export const {
  prod: previewFederationLink,
  dev: previewFederationLinkDev,
} = defineDualCallable(handlePreviewFederationLink);

export const {
  prod: linkTeamFederation,
  dev: linkTeamFederationDev,
} = defineDualCallable({ timeoutSeconds: 120 }, handleLinkTeamFederation);

export const {
  prod: unlinkTeamFederation,
  dev: unlinkTeamFederationDev,
} = defineDualCallable(handleUnlinkTeamFederation);

export const {
  prod: refreshTeamFederation,
  dev: refreshTeamFederationDev,
} = defineDualCallable({ timeoutSeconds: 120 }, handleRefreshTeamFederation);
