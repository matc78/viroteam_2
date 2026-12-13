"use client";

import { useAuth } from "@/lib/firebase/AuthProvider";
import type { FeeTrackingRow } from "@/lib/dashboard/feesTracking";
import {
  FeeAidStatuses,
  MemberFeeStatuses,
} from "@/lib/firebase/constants";
import type { FeeTier } from "@/lib/firebase/feeService";
import { RoleBadge } from "./RoleBadge";
import { isCurrentUserMember, YouChip } from "./YouChip";
import { StatusBadge } from "@/components/ui/StatusBadge";
import { feeStatusTone } from "./feesTrackingView";
import { formatEuros } from "./feesFormat";
import styles from "./FeesTrackingPanel.module.css";

type FeeTrackingRowItemProps = {
  row: FeeTrackingRow;
  tiers: FeeTier[];
  checked: boolean;
  busy: boolean;
  disabled: boolean;
  readOnly?: boolean;
  onToggleSelect: () => void;
  onCorrect: () => void;
  onAidStatus: (
    aidId: string,
    status:
      | typeof FeeAidStatuses.validated
      | typeof FeeAidStatuses.rejected,
  ) => void;
};

export function FeeTrackingRowItem({
  row,
  tiers,
  checked,
  busy,
  disabled,
  readOnly = false,
  onToggleSelect,
  onCorrect,
  onAidStatus,
}: FeeTrackingRowItemProps) {
  const { user } = useAuth();
  const isSelf = isCurrentUserMember(row, user?.uid);
  const isExonere = row.status === MemberFeeStatuses.exonere;
  const tierLabel = row.tierId
    ? (tiers.find((tier) => tier.tierId === row.tierId)?.label ?? "Cotisation")
    : null;

  return (
    <>
      <tr
        data-done={row.needsAction ? undefined : "true"}
        data-checked={checked ? "true" : undefined}
      >
        {!readOnly ? (
          <td className={styles.checkCol}>
            <input
              className={styles.checkbox}
              type="checkbox"
              checked={checked}
              disabled={disabled}
              aria-label={`Sélectionner ${row.displayName}`}
              onChange={onToggleSelect}
            />
          </td>
        ) : null}
        <td>
          <span className={styles.rowName}>
            {row.displayName}
            <RoleBadge role={row.badge} size="sm" iconOnly />
            {isSelf ? <YouChip /> : null}
          </span>
          {row.sportCategories.length > 0 ? (
            <span className={styles.rowSub}>
              {row.sportCategories.join(" · ")}
            </span>
          ) : null}
        </td>
        <td>
          <StatusBadge tone={feeStatusTone(row.status)}>
            {row.feeStatusLabel}
          </StatusBadge>
          {row.pendingAids.length > 0 ? (
            <StatusBadge tone="info" className={styles.aidBadge}>
              Aide
            </StatusBadge>
          ) : null}
        </td>
        <td>
          {tierLabel ?? (
            <span className={styles.muted}>
              {isExonere ? "—" : "Non assignée"}
            </span>
          )}
        </td>
        <td>
          {row.teamNames.length > 0 ? (
            row.teamNames.join(", ")
          ) : (
            <span className={styles.muted}>—</span>
          )}
        </td>
        <td>
          {row.paymentMethodLabel ? (
            <span className={styles.paymentMethod}>{row.paymentMethodLabel}</span>
          ) : (
            <span className={styles.muted}>—</span>
          )}
        </td>
        <td>
          {isExonere || !row.tierId ? (
            <span className={styles.muted}>—</span>
          ) : (
            <span className={styles.amounts}>
              <span className={styles.amountLine}>
                Dû {formatEuros(row.amountDueCents)}
              </span>
              <span
                className={styles.amountLine}
                data-paid={row.amountPaidCents > 0 ? "true" : undefined}
              >
                Payé {formatEuros(row.amountPaidCents)}
              </span>
              {row.remainingCents > 0 ? (
                <span className={styles.remaining}>
                  Reste {formatEuros(row.remainingCents)}
                </span>
              ) : null}
            </span>
          )}
        </td>
        {!readOnly ? (
          <td>
            <div className={styles.rowActions}>
              <button
                type="button"
                className={styles.outlineButton}
                disabled={disabled}
                onClick={onCorrect}
                title={
                  isExonere
                    ? "Désexonérer ou corriger"
                    : "Corriger tarif, montant, reste dû…"
                }
              >
                {busy ? "…" : "Corriger"}
              </button>
            </div>
          </td>
        ) : null}
      </tr>

      {row.pendingAids.map((aid) => (
        <tr key={`${row.memberId}-${aid.id}`} className={styles.aidRow}>
          {!readOnly ? <td /> : null}
          <td colSpan={readOnly ? 6 : 6}>
            <span className={styles.aidLabel}>
              Aide · {aid.label || aid.type} — {formatEuros(aid.amountCents)}
            </span>
          </td>
          {!readOnly ? (
            <td>
              <div className={styles.rowActions}>
                <button
                  type="button"
                  className={styles.actionButton}
                  disabled={disabled}
                  onClick={() => onAidStatus(aid.id, FeeAidStatuses.validated)}
                >
                  Valider
                </button>
                <button
                  type="button"
                  className={styles.ghostButton}
                  disabled={disabled}
                  onClick={() => onAidStatus(aid.id, FeeAidStatuses.rejected)}
                >
                  Refuser
                </button>
              </div>
            </td>
          ) : null}
        </tr>
      ))}
    </>
  );
}
