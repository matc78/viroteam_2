import {
  collection,
  getDocs,
  limit,
  query,
  where,
  type Timestamp,
} from "firebase/firestore";
import { getAppFirestore } from "./app";
import { Collections, Fields } from "./constants";
import {
  acknowledgePlanningNotice as acknowledgePlanningNoticeCallable,
  restoreFederationEvent as restoreFederationEventCallable,
} from "./callableService";

/** Kinds de notices planning (Functions). */
export const PlanningNoticeKinds = {
  applied: "ffvb_applied",
  restore: "ffvb_restore",
} as const;

export type PlanningNoticeKind =
  (typeof PlanningNoticeKinds)[keyof typeof PlanningNoticeKinds];

export type PlanningNoticeChange = {
  field: string;
  from: string | null;
  to: string | null;
};

export type PlanningNoticeView = {
  id: string;
  kind: PlanningNoticeKind | string;
  eventId: string;
  teamId: string;
  summary: string;
  opponentName: string | null;
  changes: PlanningNoticeChange[];
  recipientMemberIds: string[];
  ackedBy: Record<string, number>;
  createdAtMs: number;
};

function noticesCol(clubId: string) {
  return collection(
    getAppFirestore(),
    Collections.clubs,
    clubId,
    Collections.planningNotices,
  );
}

function parseNotice(
  id: string,
  data: Record<string, unknown>,
): PlanningNoticeView {
  const changesRaw = Array.isArray(data.changes) ? data.changes : [];
  const changes: PlanningNoticeChange[] = [];
  for (const entry of changesRaw) {
    if (!entry || typeof entry !== "object") continue;
    const row = entry as Record<string, unknown>;
    changes.push({
      field: String(row.field ?? ""),
      from: typeof row.from === "string" ? row.from : null,
      to: typeof row.to === "string" ? row.to : null,
    });
  }
  const ackedRaw =
    data[Fields.ackedBy] && typeof data[Fields.ackedBy] === "object"
      ? (data[Fields.ackedBy] as Record<string, unknown>)
      : {};
  const ackedBy: Record<string, number> = {};
  for (const [uid, value] of Object.entries(ackedRaw)) {
    if (value && typeof value === "object" && "toMillis" in value) {
      ackedBy[uid] = (value as Timestamp).toMillis();
    }
  }
  const created = data[Fields.createdAt];
  return {
    id,
    kind: String(data[Fields.kind] ?? ""),
    eventId: String(data[Fields.eventId] ?? ""),
    teamId: String(data[Fields.teamId] ?? ""),
    summary: String(data[Fields.summary] ?? ""),
    opponentName:
      typeof data[Fields.opponentName] === "string"
        ? String(data[Fields.opponentName])
        : null,
    changes,
    recipientMemberIds: Array.isArray(data[Fields.recipientMemberIds])
      ? (data[Fields.recipientMemberIds] as unknown[]).map(String)
      : [],
    ackedBy,
    createdAtMs:
      created && typeof created === "object" && "toMillis" in created
        ? (created as Timestamp).toMillis()
        : 0,
  };
}

/**
 * Notices que [memberId] n’a pas encore traitées. Requête sur
 * `pendingMemberIds` (vidé à l’acquittement et à la clôture) : les notices
 * traitées ne comptent jamais dans la limite.
 */
export async function listPendingPlanningNotices(
  clubId: string,
  memberId: string,
): Promise<PlanningNoticeView[]> {
  if (!clubId || !memberId) return [];
  const snap = await getDocs(
    query(
      noticesCol(clubId),
      where(Fields.pendingMemberIds, "array-contains", memberId),
      limit(40),
    ),
  );
  return snap.docs
    .map((docSnap) =>
      parseNotice(docSnap.id, docSnap.data() as Record<string, unknown>),
    )
    .filter((notice) => !notice.ackedBy[memberId])
    .sort((a, b) => b.createdAtMs - a.createdAtMs);
}

/** Acquitte une notice. */
export async function acknowledgePlanningNotice(params: {
  clubId: string;
  noticeId: string;
}): Promise<void> {
  await acknowledgePlanningNoticeCallable(params);
}

/** Rétablit un match FFVB annulé. */
export async function restoreFederationEvent(params: {
  clubId: string;
  eventId: string;
  noticeId?: string;
}): Promise<void> {
  await restoreFederationEventCallable(params);
}
