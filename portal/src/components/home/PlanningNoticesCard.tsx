"use client";

import { useCallback, useEffect, useState } from "react";
import { Card, CardHeader } from "@/components/ui/Card";
import { StatusBadge } from "@/components/ui/StatusBadge";
import { useToast } from "@/components/ToastProvider";
import { planningNoticeCopy } from "@/lib/copy/planningNoticeCopy";
import {
  acknowledgePlanningNotice,
  listPendingPlanningNotices,
  PlanningNoticeKinds,
  restoreFederationEvent,
  type PlanningNoticeView,
} from "@/lib/firebase/planningNoticeService";
import styles from "./home.module.css";
import noticeStyles from "./PlanningNoticesCard.module.css";

type PlanningNoticesCardProps = {
  clubId: string;
  memberId: string;
};

/**
 * Notices FFVB à acquitter / rétablir, affichées sur l’accueil staff
 * (complète le bandeau « À traiter »).
 */
export function PlanningNoticesCard({
  clubId,
  memberId,
}: PlanningNoticesCardProps) {
  const { showToast } = useToast();
  const [notices, setNotices] = useState<PlanningNoticeView[]>([]);
  const [busyId, setBusyId] = useState<string | null>(null);

  const reload = useCallback(async () => {
    if (!clubId || !memberId) {
      setNotices([]);
      return;
    }
    try {
      setNotices(await listPendingPlanningNotices(clubId, memberId));
    } catch {
      setNotices([]);
    }
  }, [clubId, memberId]);

  useEffect(() => {
    void reload();
  }, [reload]);

  if (notices.length === 0) return null;

  async function onAck(notice: PlanningNoticeView) {
    setBusyId(notice.id);
    try {
      await acknowledgePlanningNotice({
        clubId,
        noticeId: notice.id,
      });
      showToast(planningNoticeCopy.ackSuccess, "success");
      await reload();
    } catch {
      showToast(planningNoticeCopy.actionFailed, "error");
    } finally {
      setBusyId(null);
    }
  }

  async function onRestore(notice: PlanningNoticeView) {
    setBusyId(notice.id);
    try {
      await restoreFederationEvent({
        clubId,
        eventId: notice.eventId,
        noticeId: notice.id,
      });
      showToast(planningNoticeCopy.restoreSuccess, "success");
      await reload();
    } catch {
      showToast(planningNoticeCopy.actionFailed, "error");
    } finally {
      setBusyId(null);
    }
  }

  return (
    <Card
      padding="none"
      variant="attention"
      className={styles.section}
      aria-labelledby="planning-notices-title"
    >
      <CardHeader
        title="Planning fédération"
        titleId="planning-notices-title"
        action={
          <StatusBadge tone="warning">
            {notices.length} point{notices.length > 1 ? "s" : ""}
          </StatusBadge>
        }
      />
      <ul className={noticeStyles.list}>
        {notices.map((notice) => {
          const isRestore = notice.kind === PlanningNoticeKinds.restore;
          const busy = busyId === notice.id;
          return (
            <li key={notice.id} className={noticeStyles.item}>
              <p className={noticeStyles.title}>
                {isRestore
                  ? planningNoticeCopy.restoreTitle
                  : planningNoticeCopy.appliedTitle}
              </p>
              {notice.opponentName ? (
                <p className={noticeStyles.meta}>vs {notice.opponentName}</p>
              ) : null}
              <p className={noticeStyles.detail}>{notice.summary}</p>
              <div className={noticeStyles.actions}>
                {isRestore ? (
                  <>
                    <button
                      type="button"
                      className={noticeStyles.secondary}
                      disabled={busy}
                      onClick={() => void onAck(notice)}
                    >
                      {planningNoticeCopy.keepCanceled}
                    </button>
                    <button
                      type="button"
                      className={noticeStyles.primary}
                      disabled={busy}
                      onClick={() => void onRestore(notice)}
                    >
                      {planningNoticeCopy.restore}
                    </button>
                  </>
                ) : (
                  <button
                    type="button"
                    className={noticeStyles.primary}
                    disabled={busy}
                    onClick={() => void onAck(notice)}
                  >
                    {planningNoticeCopy.ack}
                  </button>
                )}
              </div>
            </li>
          );
        })}
      </ul>
    </Card>
  );
}
