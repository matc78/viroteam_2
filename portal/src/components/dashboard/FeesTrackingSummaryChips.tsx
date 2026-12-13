"use client";

import type { FeesTrackingData } from "@/lib/dashboard/feesTracking";
import type { FeesStatusView } from "./feesTrackingView";
import styles from "./FeesTrackingPanel.module.css";

type FeesTrackingSummaryChipsProps = {
  data: FeesTrackingData;
  statusView: FeesStatusView;
  onStatusViewChange: (view: FeesStatusView) => void;
};

/** Tuiles de synthèse : bascule la vue de suivi (à traiter, reste dû…). */
export function FeesTrackingSummaryChips({
  data,
  statusView,
  onStatusViewChange,
}: FeesTrackingSummaryChipsProps) {
  return (
    <div className={styles.summary} role="toolbar" aria-label="Vues de suivi">
      <button
        type="button"
        className={styles.summaryChip}
        data-tone="action"
        data-active={statusView === "pending" ? "true" : undefined}
        aria-pressed={statusView === "pending"}
        onClick={() => onStatusViewChange("pending")}
      >
        <strong>{data.counts.needsAction}</strong> à traiter
      </button>
      <button
        type="button"
        className={styles.summaryChip}
        data-tone="due"
        data-active={statusView === "due" ? "true" : undefined}
        aria-pressed={statusView === "due"}
        onClick={() => onStatusViewChange("due")}
      >
        <strong>{data.counts.remainingDue}</strong> avec reste dû
      </button>
      {data.counts.partial > 0 ? (
        <button
          type="button"
          className={styles.summaryChip}
          data-tone="partial"
          data-active={statusView === "partial" ? "true" : undefined}
          aria-pressed={statusView === "partial"}
          onClick={() => onStatusViewChange("partial")}
        >
          <strong>{data.counts.partial}</strong> partiel
          {data.counts.partial > 1 ? "s" : ""}
        </button>
      ) : null}
      <button
        type="button"
        className={styles.summaryChip}
        data-tone="paid"
        data-active={statusView === "paid" ? "true" : undefined}
        aria-pressed={statusView === "paid"}
        onClick={() => onStatusViewChange("paid")}
      >
        <strong>{data.counts.paid}</strong> à jour
      </button>
      {data.counts.pendingAids > 0 ? (
        // Les aides en attente font partie de « à traiter ».
        <button
          type="button"
          className={styles.summaryChip}
          data-tone="aid"
          aria-pressed={statusView === "pending"}
          title="Afficher les fiches à traiter"
          onClick={() => onStatusViewChange("pending")}
        >
          <strong>{data.counts.pendingAids}</strong> aide
          {data.counts.pendingAids > 1 ? "s" : ""} à valider
        </button>
      ) : null}
    </div>
  );
}
