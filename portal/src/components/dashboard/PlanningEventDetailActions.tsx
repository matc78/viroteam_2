"use client";

import Link from "next/link";
import { useOptionalPageLoad } from "@/components/common/PageLoadProvider";
import { convocationsCopy } from "@/lib/copy/convocationsCopy";
import { eventEditCopy } from "@/lib/copy/eventEditCopy";
import { eventLifecycleCopy } from "@/lib/copy/eventLifecycleCopy";
import { lineupCopy } from "@/lib/copy/lineupCopy";
import type {
  LifecycleAction,
  LifecyclePrompt,
} from "@/components/dashboard/useEventDetailLifecycle";
import styles from "./PlanningEventDetailPanel.module.css";

type PlanningEventDetailActionsProps = {
  /** Lien « Préparer la séance », sinon masqué. */
  prepareHref: string | null;
  /** Lien « Compos » (coach d’un match de son équipe), sinon masqué. */
  lineupHref?: string | null;
  canSendPush: boolean;
  sendingPush: boolean;
  onSendPush: () => void;
  onEdit?: () => void;
  onManageConvocations?: () => void;
  /** Annuler / supprimer affichés (droit planning sur l'événement). */
  showLifecycleActions: boolean;
  /** La suppression n’apparaît que pour un event manuel. */
  canDeleteEvent: boolean;
  lifecycleBusy: boolean;
  lifecyclePrompt: LifecyclePrompt | null;
  onBeginLifecycle: (action: LifecycleAction) => void;
  onRunLifecycle: (action: LifecycleAction, scope: "single" | "series") => void;
  onDismissLifecycle: () => void;
};

/** Bloc d'actions du panneau : préparation, push, édition, cycle de vie. */
export function PlanningEventDetailActions({
  prepareHref,
  lineupHref = null,
  canSendPush,
  sendingPush,
  onSendPush,
  onEdit,
  onManageConvocations,
  showLifecycleActions,
  canDeleteEvent,
  lifecycleBusy,
  lifecyclePrompt,
  onBeginLifecycle,
  onRunLifecycle,
  onDismissLifecycle,
}: PlanningEventDetailActionsProps) {
  const pageLoad = useOptionalPageLoad();
  const hasActions =
    Boolean(onEdit) ||
    Boolean(onManageConvocations) ||
    Boolean(prepareHref) ||
    Boolean(lineupHref) ||
    (canSendPush) ||
    showLifecycleActions;

  if (!hasActions) return null;

  return (
    <div className={styles.pushActions}>
      {prepareHref ? (
        <Link className={styles.pushButton} href={prepareHref}>
          Préparer la séance
        </Link>
      ) : null}
      {lineupHref ? (
        <Link
          className={styles.pushButton}
          href={lineupHref}
          onClick={() => pageLoad?.beginPageLoad(lineupHref)}
        >
          {lineupCopy.actionShort}
        </Link>
      ) : null}
      {canSendPush ? (
        <button
          type="button"
          className={styles.pushButton}
          disabled={sendingPush}
          onClick={onSendPush}
        >
          {sendingPush ? "Envoi…" : "Envoyer une notification"}
        </button>
      ) : null}
      {onEdit || onManageConvocations ? (
        <div className={styles.modActionsRow}>
          {onEdit ? (
            <button
              type="button"
              className={styles.pushButton}
              onClick={onEdit}
            >
              {eventEditCopy.editAction}
            </button>
          ) : null}
          {onManageConvocations ? (
            <button
              type="button"
              className={styles.pushButton}
              onClick={onManageConvocations}
            >
              {convocationsCopy.manageActionShort}
            </button>
          ) : null}
        </div>
      ) : null}
      {showLifecycleActions && !lifecyclePrompt ? (
        <div className={styles.modActionsRow}>
          <button
            type="button"
            className={`${styles.pushButton} ${styles.dangerButton}`}
            disabled={lifecycleBusy}
            onClick={() => onBeginLifecycle("cancel")}
          >
            {eventLifecycleCopy.cancelAction}
          </button>
          {canDeleteEvent ? (
            <button
              type="button"
              className={`${styles.pushButton} ${styles.dangerButton}`}
              disabled={lifecycleBusy}
              onClick={() => onBeginLifecycle("delete")}
            >
              {eventLifecycleCopy.deleteAction}
            </button>
          ) : null}
        </div>
      ) : null}
      {lifecyclePrompt ? (
        <div
          className={styles.lifecyclePrompt}
          role="group"
          aria-label={
            lifecyclePrompt.action === "cancel"
              ? eventLifecycleCopy.cancelTitle
              : eventLifecycleCopy.deleteTitle
          }
        >
          <p className={styles.lifecycleTitle}>
            {lifecyclePrompt.step === "scope"
              ? lifecyclePrompt.action === "cancel"
                ? eventLifecycleCopy.cancelSeriesTitle
                : eventLifecycleCopy.deleteSeriesTitle
              : lifecyclePrompt.action === "cancel"
                ? eventLifecycleCopy.cancelTitle
                : eventLifecycleCopy.deleteTitle}
          </p>
          <p className={styles.lifecycleBody}>
            {lifecyclePrompt.step === "scope"
              ? lifecyclePrompt.action === "cancel"
                ? eventLifecycleCopy.cancelSeriesBody
                : eventLifecycleCopy.deleteSeriesBody
              : lifecyclePrompt.action === "cancel"
                ? eventLifecycleCopy.cancelBody
                : eventLifecycleCopy.deleteBody}
          </p>
          <div className={styles.lifecycleActions}>
            <button
              type="button"
              className={styles.pushButton}
              disabled={lifecycleBusy}
              onClick={onDismissLifecycle}
            >
              {eventLifecycleCopy.back}
            </button>
            {lifecyclePrompt.step === "scope" ? (
              <>
                <button
                  type="button"
                  className={`${styles.pushButton} ${styles.dangerButton}`}
                  disabled={lifecycleBusy}
                  onClick={() => onRunLifecycle(lifecyclePrompt.action, "single")}
                >
                  {lifecycleBusy
                    ? eventLifecycleCopy.working
                    : eventLifecycleCopy.thisEventOnly}
                </button>
                <button
                  type="button"
                  className={`${styles.pushButton} ${styles.dangerButton}`}
                  disabled={lifecycleBusy}
                  onClick={() => onRunLifecycle(lifecyclePrompt.action, "series")}
                >
                  {lifecycleBusy
                    ? eventLifecycleCopy.working
                    : eventLifecycleCopy.wholeSeries}
                </button>
              </>
            ) : (
              <button
                type="button"
                className={`${styles.pushButton} ${styles.dangerButton}`}
                disabled={lifecycleBusy}
                onClick={() => onRunLifecycle(lifecyclePrompt.action, "single")}
              >
                {lifecycleBusy
                  ? eventLifecycleCopy.working
                  : lifecyclePrompt.action === "cancel"
                    ? eventLifecycleCopy.confirmCancel
                    : eventLifecycleCopy.confirmDelete}
              </button>
            )}
          </div>
        </div>
      ) : null}
    </div>
  );
}
