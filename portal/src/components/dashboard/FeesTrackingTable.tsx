"use client";

import type { FeeTrackingRow } from "@/lib/dashboard/feesTracking";
import type { FeeTier } from "@/lib/firebase/feeService";
import { FadeScrollArea } from "@/components/dashboard/FadeScrollArea";
import type { FeeAidActionStatus } from "./feesTrackingView";
import { FeeTrackingRowItem } from "./FeeTrackingRowItem";
import styles from "./FeesTrackingPanel.module.css";

type FeesTrackingTableProps = {
  rows: FeeTrackingRow[];
  tiers: FeeTier[];
  selectedIds: Set<string>;
  busy: boolean;
  busyMemberId: string | null;
  readOnly?: boolean;
  onToggleAllVisible: () => void;
  onToggleSelect: (memberId: string) => void;
  onCorrect: (row: FeeTrackingRow) => void;
  onAidStatus: (
    row: FeeTrackingRow,
    aidId: string,
    status: FeeAidActionStatus,
  ) => void;
};

/** Tableau du suivi cotisations : en-tête avec sélection globale + lignes. */
export function FeesTrackingTable({
  rows,
  tiers,
  selectedIds,
  busy,
  busyMemberId,
  readOnly = false,
  onToggleAllVisible,
  onToggleSelect,
  onCorrect,
  onAidStatus,
}: FeesTrackingTableProps) {
  const allVisibleSelected =
    rows.length > 0 && rows.every((row) => selectedIds.has(row.memberId));
  const someVisibleSelected =
    rows.some((row) => selectedIds.has(row.memberId)) && !allVisibleSelected;

  return (
    <FadeScrollArea className={styles.tableWrap} axis="horizontal">
      <table className={styles.table}>
        <thead>
          <tr>
            {!readOnly ? (
              <th scope="col" className={styles.checkCol}>
                <input
                  className={styles.checkbox}
                  type="checkbox"
                  checked={allVisibleSelected}
                  ref={(element) => {
                    if (element) element.indeterminate = someVisibleSelected;
                  }}
                  aria-label="Tout sélectionner"
                  onChange={onToggleAllVisible}
                />
              </th>
            ) : null}
            <th scope="col">Nom</th>
            <th scope="col">Statut</th>
            <th scope="col">Cotisation</th>
            <th scope="col">Équipe</th>
            <th scope="col">Paiement</th>
            <th scope="col">Montants</th>
            {!readOnly ? <th scope="col">Actions</th> : null}
          </tr>
        </thead>
        <tbody>
          {rows.map((row) => (
            <FeeTrackingRowItem
              key={row.memberId}
              row={row}
              tiers={tiers}
              checked={selectedIds.has(row.memberId)}
              busy={busyMemberId === row.memberId}
              disabled={busy}
              readOnly={readOnly}
              onToggleSelect={() => onToggleSelect(row.memberId)}
              onCorrect={() => onCorrect(row)}
              onAidStatus={(aidId, status) => onAidStatus(row, aidId, status)}
            />
          ))}
        </tbody>
      </table>
    </FadeScrollArea>
  );
}
