/**
 * Re-keying d'une fiche membre sur l'uid de son compte (I/O Firestore).
 *
 * N'importe pas `db.ts` : la base est passée en paramètre, pour que
 * `tool/rekey_linked_members.mjs` réutilise ce module tel quel.
 * Décision et invariant : voir `memberRekeyPlan.ts`.
 */
import {
  FieldValue,
  type DocumentData,
  type DocumentReference,
  type DocumentSnapshot,
  type Firestore,
  type QueryDocumentSnapshot,
  type Transaction,
} from "firebase-admin/firestore";
import { accountUidOf, stringArray } from "./common";
import { adminIdsUpdate } from "./permissionsCatalog";
import { mergeMemberDocs, rewriteParentLinks } from "./memberRekeyPlan";
import {
  type RekeyReferencesReport,
  REKEY_FAILED_AT_FIELD,
  REKEY_FAILURE_COUNT_FIELD,
  REKEY_LAST_ERROR_FIELD,
  rewriteMemberReferences,
} from "./memberRekeyReferences";

export * from "./memberRekeyReferences";

/** Re-keying impossible sans décision humaine (ou fiche absente). */
export class MemberRekeyError extends Error {
  constructor(
    readonly code: "source-missing" | "account-conflict" | "collision",
    message: string,
  ) {
    super(message);
  }
}

/** Lectures du cœur transactionnel (toutes faites avant la moindre écriture). */
export type RekeyCoreState = {
  clubId: string;
  fromMemberId: string;
  uid: string;
  clubRef: DocumentReference;
  sourceRef: DocumentReference;
  targetRef: DocumentReference;
  club: DocumentSnapshot;
  source: DocumentSnapshot;
  target: DocumentSnapshot;
  sourceGuardians: QueryDocumentSnapshot[];
  targetGuardianIds: Set<string>;
  parents: DocumentSnapshot[];
};

/** Issue du cœur : fiche déplacée, fusionnée avec une fiche existante, ou déjà faite. */
export type RekeyCoreOutcome = "done" | "merged" | "already";

/** Rapport complet d'un re-keying. */
export type RekeyReport = {
  core: RekeyCoreOutcome | "skipped";
  skippedReason?: MemberRekeyError["code"];
  references?: RekeyReferencesReport;
};

/** Ids précédents d'une fiche (`formerMemberIds`). */
export function formerMemberIdsOf(data: DocumentData | undefined): string[] {
  return stringArray(data?.formerMemberIds);
}

/**
 * Lit (dans [tx]) tout ce qu'il faut pour re-keyer `members/{fromMemberId}`
 * vers `members/{uid}` : fiches, guardians des deux côtés, parents, club.
 */
export async function readRekeyCore(
  tx: Transaction,
  params: { firestore: Firestore; clubId: string; fromMemberId: string; uid: string },
): Promise<RekeyCoreState> {
  const { firestore, clubId, fromMemberId, uid } = params;
  const clubRef = firestore.collection("clubs").doc(clubId);
  const sourceRef = clubRef.collection("members").doc(fromMemberId);
  const targetRef = clubRef.collection("members").doc(uid);
  const [club, source, target] = await tx.getAll(clubRef, sourceRef, targetRef);
  const [sourceGuardiansSnap, targetGuardiansSnap] = await Promise.all([
    tx.get(sourceRef.collection("guardians")),
    tx.get(targetRef.collection("guardians")),
  ]);
  const parentRefs = sourceGuardiansSnap.docs.map((doc) =>
    firestore.collection("users").doc(doc.id),
  );
  const parents = parentRefs.length > 0 ? await tx.getAll(...parentRefs) : [];
  return {
    clubId,
    fromMemberId,
    uid,
    clubRef,
    sourceRef,
    targetRef,
    club,
    source,
    target,
    sourceGuardians: sourceGuardiansSnap.docs,
    targetGuardianIds: new Set(targetGuardiansSnap.docs.map((doc) => doc.id)),
    parents,
  };
}

/**
 * Écrit (dans [tx]) la fiche sous `members/{uid}`, déplace ses guardians,
 * réécrit `parentLinks` et `club.adminIds`, supprime l'ancienne fiche.
 * [extraFields] (valeurs simples, pas de `FieldValue.delete`) complète la
 * fiche, ex. le profil lors d'une acceptation d'invitation.
 * Lève [MemberRekeyError] si la fiche est liée à un autre compte, ou si une
 * fiche existe déjà à l'uid sans [mergeDuplicates].
 */
export function writeRekeyCore(
  tx: Transaction,
  state: RekeyCoreState,
  options: { extraFields?: Record<string, unknown>; mergeDuplicates?: boolean } = {},
): RekeyCoreOutcome {
  const { clubId, fromMemberId: from, uid } = state;
  if (!state.source.exists) {
    if (formerMemberIdsOf(state.target.data()).includes(from)) return "already";
    throw new MemberRekeyError("source-missing", "Fiche membre introuvable");
  }
  const sourceData = state.source.data()!;
  const targetData = state.target.exists ? state.target.data()! : null;
  for (const linked of [accountUidOf(sourceData), accountUidOf(targetData)]) {
    if (linked && linked !== uid) {
      throw new MemberRekeyError(
        "account-conflict",
        "Cette fiche est déjà liée à un autre compte",
      );
    }
  }
  if (targetData && !options.mergeDuplicates) {
    throw new MemberRekeyError(
      "collision",
      "Une autre fiche existe déjà pour ce compte",
    );
  }

  const base = targetData ? mergeMemberDocs(sourceData, targetData) : { ...sourceData };
  delete base.activeInvitationId;
  // Champs v1 : la clé est l'id du doc, le compte est `accountUid`, les
  // droits sont `permissions` (plus de rôle ni de `coachInfo`).
  delete base.memberId;
  delete base.userId;
  delete base.role;
  delete base.coachInfo;
  tx.set(state.targetRef, {
    ...base,
    ...options.extraFields,
    accountUid: uid,
    formerMemberIds: [...new Set([...formerMemberIdsOf(base), from])],
    rekeyPendingFrom: from,
    updatedAt: FieldValue.serverTimestamp(),
  });

  for (const guardian of state.sourceGuardians) {
    if (!state.targetGuardianIds.has(guardian.id)) {
      tx.set(state.targetRef.collection("guardians").doc(guardian.id), {
        ...guardian.data(),
        memberId: uid,
      });
    }
    tx.delete(guardian.ref);
  }
  for (const parent of state.parents) {
    const nextLinks = rewriteParentLinks(parent.get("parentLinks"), clubId, from, uid);
    if (nextLinks) tx.update(parent.ref, { parentLinks: nextLinks });
  }

  tx.delete(state.sourceRef);

  const clubData = state.club.data() ?? {};
  const clubPatch: Record<string, unknown> = {};
  // La fiche devient liée : elle entre dans l'index des admins si elle porte
  // le droit Administrateur (une fiche non liée n'y figure jamais).
  const nextAdminIds = adminIdsUpdate({
    adminIds: stringArray(clubData.adminIds),
    memberId: uid,
    linked: true,
    permissions: base.permissions,
    formerMemberIds: [from],
  });
  if (nextAdminIds) clubPatch.adminIds = nextAdminIds;
  if (targetData) {
    clubPatch.memberCount = Math.max(0, Number(clubData.memberCount ?? 0) - 1);
  }
  if (state.club.exists && Object.keys(clubPatch).length > 0) {
    tx.update(state.clubRef, {
      ...clubPatch,
      updatedAt: FieldValue.serverTimestamp(),
    });
  }
  return targetData ? "merged" : "done";
}

/**
 * [rewriteMemberReferences] avec relances (backoff exponentiel). Après le
 * dernier échec, l'état incomplet reste persistant sur la fiche
 * `members/{uid}` : `rekeyPendingFrom` (posé par [writeRekeyCore]) plus
 * `rekeyFailedAt` / `rekeyFailureCount` / `rekeyLastError` ; la tâche
 * planifiée `scheduleMemberRekeyResume` reprend alors la réécriture.
 * Ne lève jamais : retourne `null` si toutes les tentatives ont échoué.
 */
export async function rewriteMemberReferencesWithRetry(params: {
  firestore: Firestore;
  clubId: string;
  from: string;
  uid: string;
  attempts?: number;
  baseDelayMs?: number;
}): Promise<RekeyReferencesReport | null> {
  const attempts = Math.max(1, params.attempts ?? 3);
  const baseDelayMs = params.baseDelayMs ?? 500;
  let lastError: unknown = null;
  for (let attempt = 0; attempt < attempts; attempt += 1) {
    try {
      return await rewriteMemberReferences(params);
    } catch (error) {
      lastError = error;
      if (attempt < attempts - 1) {
        await new Promise((resolve) => setTimeout(resolve, baseDelayMs * 2 ** attempt));
      }
    }
  }
  console.error("rewriteMemberReferences failed (reprise planifiée)", {
    clubId: params.clubId,
    from: params.from,
    error: lastError,
  });
  try {
    await params.firestore
      .collection("clubs")
      .doc(params.clubId)
      .collection("members")
      .doc(params.uid)
      .update({
        [REKEY_FAILED_AT_FIELD]: FieldValue.serverTimestamp(),
        [REKEY_FAILURE_COUNT_FIELD]: FieldValue.increment(1),
        [REKEY_LAST_ERROR_FIELD]: String(
          lastError instanceof Error ? lastError.message : lastError,
        ).slice(0, 500),
      });
  } catch (markError) {
    console.error("rewriteMemberReferences: marquage de l'échec impossible", {
      clubId: params.clubId,
      uid: params.uid,
      markError,
    });
  }
  return null;
}

/**
 * Re-keye `members/{fromMemberId}` vers `members/{uid}` puis réécrit toutes
 * ses références. Reprend un re-keying interrompu (fiche déjà déplacée).
 * Sans [mergeDuplicates], une fiche déjà présente à l'uid est signalée
 * (`skipped` / `collision`) au lieu d'être fusionnée.
 */
export async function rekeyMemberToAccount(params: {
  firestore: Firestore;
  clubId: string;
  fromMemberId: string;
  uid: string;
  mergeDuplicates?: boolean;
}): Promise<RekeyReport> {
  const { firestore, clubId, fromMemberId, uid } = params;
  if (!fromMemberId || !uid || fromMemberId === uid) return { core: "already" };
  let core: RekeyCoreOutcome;
  try {
    core = await firestore.runTransaction(async (tx) => {
      const state = await readRekeyCore(tx, { firestore, clubId, fromMemberId, uid });
      return writeRekeyCore(tx, state, { mergeDuplicates: params.mergeDuplicates });
    });
  } catch (error) {
    if (error instanceof MemberRekeyError) {
      return { core: "skipped", skippedReason: error.code };
    }
    throw error;
  }
  const references = await rewriteMemberReferences({
    firestore,
    clubId,
    from: fromMemberId,
    uid,
  });
  return { core, references };
}
