"use client";

import type { FeeTier } from "@/lib/firebase/feeService";
import { PlanningSelect } from "./PlanningSelect";
import { tierOptionLabel } from "./feesTrackingView";
import styles from "./FeesTrackingPanel.module.css";

type FeesTrackingSelectionBarProps = {
  selectedCount: number;
  busy: boolean;
  busyBulk: boolean;
  payableSelectedCount: number;
  tiers: FeeTier[];
  onClearSelection: () => void;
  onBulkTier: (tierId: string) => void;
  onRelanceMailto: () => void;
  onBulkMarkPaid: () => void;
};

/** Barre d'actions sur la sélection : assigner, relancer, encaisser. */
export function FeesTrackingSelectionBar({
  selectedCount,
  busy,
  busyBulk,
  payableSelectedCount,
  tiers,
  onClearSelection,
  onBulkTier,
  onRelanceMailto,
  onBulkMarkPaid,
}: FeesTrackingSelectionBarProps) {
  return (
    <div
      className={styles.bar}
      role="region"
      aria-label="Actions sur la sélection"
    >
      <div className={styles.barSummary}>
        <strong>
          {selectedCount} sélectionné
          {selectedCount > 1 ? "s" : ""}
        </strong>
        <button
          type="button"
          className={styles.linkButton}
          disabled={busy}
          onClick={onClearSelection}
        >
          Tout désélectionner
        </button>
      </div>
      <div className={styles.barActions}>
        {tiers.length > 0 ? (
          <label className={styles.selectField}>
            <span className={styles.selectLabel}>Assigner cotisation</span>
            <PlanningSelect
              id="fees-bulk-tier"
              value=""
              aria-label="Assigner une cotisation à la sélection"
              disabled={busy}
              placement="up"
              placeholder="Choisir…"
              options={tiers.map((tier) => ({
                value: tier.tierId,
                label: tierOptionLabel(tier),
              }))}
              onChange={(next) => {
                if (!next) return;
                onBulkTier(next);
              }}
            />
          </label>
        ) : null}
        <button
          type="button"
          className={styles.barSecondaryButton}
          disabled={busy}
          onClick={onRelanceMailto}
        >
          Relancer par e-mail
        </button>
        <button
          type="button"
          className={styles.primaryButton}
          disabled={busy || payableSelectedCount === 0}
          title={
            payableSelectedCount === 0
              ? "Aucun membre avec reste dû"
              : `Enregistrer le reste dû (${payableSelectedCount})`
          }
          onClick={onBulkMarkPaid}
        >
          {busyBulk
            ? "Enregistrement…"
            : `Marquer payé (${payableSelectedCount})`}
        </button>
      </div>
    </div>
  );
}
