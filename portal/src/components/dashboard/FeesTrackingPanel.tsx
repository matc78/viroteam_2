"use client";

import { useMemo, useState } from "react";
import { useToast } from "@/components/ToastProvider";
import {
  loadFeesTrackingData,
  suggestTierIdForCategories,
  type FeeTrackingRow,
} from "@/lib/dashboard/feesTracking";
import { useAsyncClubResource } from "@/lib/dashboard/useAsyncClubResource";
import {
  ClubListenSets,
  useClubRealtimeReload,
  useIsPortalRouteActive,
} from "@/lib/dashboard/useClubRealtimeReload";
import {
  FeeAidStatuses,
  MemberFeeStatuses,
} from "@/lib/firebase/constants";
import type { ClubRecord } from "@/lib/firebase/clubService";
import {
  applyMemberFeeChanges,
  bulkValidateOfflinePayments,
  setFeeAidStatus,
} from "@/lib/firebase/feeService";
import { InlineLogoLoader } from "@/components/common/ViroLogoLoader";
import { FeesOverview } from "@/components/fees/FeesOverview";
import { CorrectMemberFeeDialog } from "@/components/dashboard/CorrectMemberFeeDialog";
import panelStyles from "./DashboardPanel.module.css";
import { DEFAULT_OFFLINE_METHOD, useFeeTrackingCorrect } from "./useFeeTrackingCorrect";
import {
  matchesStatusView,
  statusViewEmptyLabel,
  statusViewMetaLabel,
  type FeeAidActionStatus,
  type FeesStatusView,
} from "./feesTrackingView";
import { useFeesTrackingFilters } from "./useFeesTrackingFilters";
import { openRelanceMailto } from "./feesTrackingRelance";
import { FeesTrackingTable } from "./FeesTrackingTable";
import { FeesTrackingToolbar } from "./FeesTrackingToolbar";
import { FeesTrackingSummaryChips } from "./FeesTrackingSummaryChips";
import { FeesTrackingSelectionBar } from "./FeesTrackingSelectionBar";
import styles from "./FeesTrackingPanel.module.css";

/** Props du panneau suivi cotisations. */
type FeesTrackingPanelProps = {
  club: ClubRecord;
  /** Masque sélection et actions d’écriture (vue coach). */
  readOnly?: boolean;
};

/**
 * Suivi cotisations simplifié : tableau filtrable, actions directes
 * (assigner / exonérer / marquer payé / valider aides).
 */
export function FeesTrackingPanel({
  club,
  readOnly = false,
}: FeesTrackingPanelProps) {
  const { showToast } = useToast();
  const { data, loading, error, reload } = useAsyncClubResource(
    club,
    loadFeesTrackingData,
    [],
  );
  const feesActive = useIsPortalRouteActive(["/fees"]);
  useClubRealtimeReload({
    clubId: club.id,
    collections: ClubListenSets.fees,
    listenActiveMemberFees: true,
    onReload: reload,
    enabled: feesActive,
  });
  const filters = useFeesTrackingFilters();
  const { search, tierFilter, sportCategoryFilters, teamFilters, clearFilters } = filters;
  const [statusView, setStatusView] = useState<FeesStatusView>("pending");
  const [selectedIds, setSelectedIds] = useState<Set<string>>(new Set());
  const [busyMemberId, setBusyMemberId] = useState<string | null>(null);
  const [busyBulk, setBusyBulk] = useState(false);
  const correct = useFeeTrackingCorrect({
    clubId: club.id,
    data,
    reload,
  });

  const visibleRows = useMemo(() => {
    if (!data) return [];
    const needle = search.trim().toLowerCase();
    return data.rows.filter((row) => {
      if (!matchesStatusView(row, statusView)) return false;
      if (tierFilter !== "all" && row.tierId !== tierFilter) return false;
      if (
        sportCategoryFilters.length > 0 &&
        !sportCategoryFilters.some((category) =>
          row.sportCategories.includes(category),
        )
      ) {
        return false;
      }
      if (
        teamFilters.length > 0 &&
        !teamFilters.some((teamId) => row.resolvedTeamIds.includes(teamId))
      ) {
        return false;
      }
      if (!needle) return true;
      const haystack =
        `${row.firstName} ${row.lastName} ${row.displayName}`.toLowerCase();
      return haystack.includes(needle);
    });
  }, [
    data,
    search,
    statusView,
    tierFilter,
    sportCategoryFilters,
    teamFilters,
  ]);

  const payableSelectedCount = useMemo(() => {
    if (!data) return 0;
    let count = 0;
    for (const row of data.rows) {
      if (!selectedIds.has(row.memberId)) continue;
      if (!row.fee || !row.tierId) continue;
      if (row.status === MemberFeeStatuses.exonere) continue;
      if (row.remainingCents <= 0) continue;
      count += 1;
    }
    return count;
  }, [data, selectedIds]);

  const smartApplyCandidates = useMemo(() => {
    if (!data || data.season.tiers.length === 0) return [];
    return data.rows.filter((row) => {
      if (row.status === MemberFeeStatuses.exonere) return false;
      if (row.tierId) return false;
      return Boolean(
        suggestTierIdForCategories(row.sportCategories, data.season.tiers),
      );
    });
  }, [data]);

  async function handleSmartApply() {
    if (!data || busyBulk || busyMemberId != null) return;
    if (smartApplyCandidates.length === 0) return;
    const confirmed = window.confirm(
      `Application intelligente : assigner une cotisation à ${smartApplyCandidates.length} membre${smartApplyCandidates.length > 1 ? "s" : ""} selon leur catégorie sport ?`,
    );
    if (!confirmed) return;

    setBusyBulk(true);
    try {
      const changes = smartApplyCandidates.map((row) => {
        const tierId = suggestTierIdForCategories(
          row.sportCategories,
          data.season.tiers,
        )!;
        return {
          memberId: row.memberId,
          memberDisplayName: row.displayName,
          tierId,
          status: MemberFeeStatuses.aPayer,
          feeExists: Boolean(row.fee),
        };
      });
      await applyMemberFeeChanges({
        clubId: club.id,
        seasonId: data.season.id,
        changes,
      });
      showToast(
        changes.length === 1
          ? "Cotisation assignée"
          : `${changes.length} cotisations assignées`,
        "success",
      );
      await reload();
    } catch (smartError) {
      showToast(
        smartError instanceof Error
          ? smartError.message
          : "Échec de l’application intelligente",
        "error",
      );
    } finally {
      setBusyBulk(false);
    }
  }

  if (loading && !data) {
    return (
      <section className={`${panelStyles.panel} ${styles.section}`} data-tone="amber">
        <InlineLogoLoader message="Chargement du suivi…" />
      </section>
    );
  }

  if (!data) {
    return (
      <section className={`${panelStyles.panel} ${styles.section}`} data-tone="amber">
        <h2 className={styles.title}>Suivi des cotisations</h2>
        <p className={styles.lead}>
          Aucune saison active — configurez la saison pour suivre les
          cotisations.
        </p>
      </section>
    );
  }

  const allVisibleSelected =
    visibleRows.length > 0 &&
    visibleRows.every((row) => selectedIds.has(row.memberId));

  const busy = busyBulk || busyMemberId != null;

  /** Bascule la sélection globale des lignes visibles. */  function toggleAllVisible() {
    setSelectedIds((current) => {
      if (allVisibleSelected) {
        const next = new Set(current);
        for (const row of visibleRows) {
          next.delete(row.memberId);
        }
        return next;
      }
      const next = new Set(current);
      for (const row of visibleRows) {
        next.add(row.memberId);
      }
      return next;
    });
  }

  /** Bascule la sélection d'une ligne. */
  function toggleSelect(memberId: string) {
    setSelectedIds((current) => {
      const next = new Set(current);
      if (next.has(memberId)) next.delete(memberId);
      else next.add(memberId);
      return next;
    });
  }

  function openCorrectWithBusyCheck(row: FeeTrackingRow) {
    if (busy) return;
    correct.openCorrect(row);
  }

  async function handleAidStatus(
    row: FeeTrackingRow,
    aidId: string,
    aidStatus: FeeAidActionStatus,
  ) {
    if (!data || busy) return;
    setBusyMemberId(row.memberId);
    try {
      await setFeeAidStatus({
        clubId: club.id,
        seasonId: data.season.id,
        memberId: row.memberId,
        aidId,
        aidStatus,
        season: data.season,
      });
      showToast(
        aidStatus === FeeAidStatuses.validated ? "Aide validée" : "Aide refusée",
        "success",
      );
      await reload();
    } catch (aidError) {
      showToast(
        aidError instanceof Error ? aidError.message : "Échec de la validation",
        "error",
      );
    } finally {
      setBusyMemberId(null);
    }
  }

  async function applyBulkTier(tierIdRaw: string) {
    if (!data || busy || selectedIds.size === 0 || !tierIdRaw) return;
    setBusyBulk(true);
    try {
      const changes = data.rows
        .filter((row) => selectedIds.has(row.memberId))
        .map((row) => ({
          memberId: row.memberId,
          memberDisplayName: row.displayName,
          tierId: tierIdRaw,
          status: MemberFeeStatuses.aPayer,
          feeExists: Boolean(row.fee),
        }));
      await applyMemberFeeChanges({
        clubId: club.id,
        seasonId: data.season.id,
        changes,
      });
      setSelectedIds(new Set());
      showToast(
        changes.length === 1
          ? "Cotisation assignée"
          : `${changes.length} cotisations assignées`,
        "success",
      );
      await reload();
    } catch (bulkError) {
      showToast(
        bulkError instanceof Error
          ? bulkError.message
          : "Échec de l’assignation",
        "error",
      );
    } finally {
      setBusyBulk(false);
    }
  }

  async function handleBulkMarkPaid() {
    if (!data || busy || payableSelectedCount === 0) return;
    const confirmed = window.confirm(
      `Enregistrer le reste dû pour ${payableSelectedCount} membre${payableSelectedCount > 1 ? "s" : ""} (espèces) ?`,
    );
    if (!confirmed) return;

    setBusyBulk(true);
    try {
      const result = await bulkValidateOfflinePayments({
        clubId: club.id,
        seasonId: data.season.id,
        season: data.season,
        offlineMethod: DEFAULT_OFFLINE_METHOD,
        memberIds: [...selectedIds],
      });
      setSelectedIds(new Set());
      const parts = [
        result.applied > 0
          ? `${result.applied} paiement${result.applied > 1 ? "s" : ""} enregistré${result.applied > 1 ? "s" : ""}`
          : null,
        result.skipped > 0
          ? `${result.skipped} ignoré${result.skipped > 1 ? "s" : ""}`
          : null,
      ].filter(Boolean);
      showToast(parts.join(" · ") || "Aucun paiement enregistré", "success");
      await reload();
    } catch (paymentError) {
      showToast(
        paymentError instanceof Error
          ? paymentError.message
          : "Échec de l’encaissement",
        "error",
      );
    } finally {
      setBusyBulk(false);
    }
  }

  /**
   * Tuile du résumé : bascule la vue de suivi, sans les filtres secondaires
   * (la tuile compte toutes les fiches), et défile jusqu’au tableau.
   */
  function showStatusView(view: FeesStatusView) {
    setStatusView(view);
    clearFilters();
    const reduceMotion = window.matchMedia(
      "(prefers-reduced-motion: reduce)",
    ).matches;
    document
      .getElementById("fees-tracking-title")
      ?.scrollIntoView({ behavior: reduceMotion ? "auto" : "smooth", block: "start" });
  }

  return (
    <>
      <FeesOverview
        rows={data.rows}
        showCardPayments={club.onlinePaymentEnabled === true}
        onShowRemaining={() => showStatusView("due")}
        onShowNeedsAction={() => showStatusView("pending")}
      />
      <section
        className={`${panelStyles.panel} ${styles.section}`}
        data-tone="amber"
        aria-labelledby="fees-tracking-title"
      >
        <h2 id="fees-tracking-title" className={styles.title}>
          Suivi des cotisations
        </h2>
        <p className={styles.lead}>
          {readOnly
            ? `Vue lecture — saison ${data.season.seasonLabel}.`
            : `Corrigez tarif, montant ou reste dû via le bouton Corriger — saison ${data.season.seasonLabel}.`}
        </p>

        {error ? (
          <p className={styles.error} role="alert">
            {error}
          </p>
        ) : null}

        <div className={styles.summaryRow}>
          <FeesTrackingSummaryChips
            data={data}
            statusView={statusView}
            onStatusViewChange={setStatusView}
          />
          {!readOnly && smartApplyCandidates.length > 0 ? (
            <button
              type="button"
              className={styles.smartButton}
              disabled={busy}
              title={`Assigner une cotisation à ${smartApplyCandidates.length} membre${smartApplyCandidates.length > 1 ? "s" : ""} selon la catégorie sport`}
              onClick={() => void handleSmartApply()}
            >
              {busyBulk ? "Application…" : "Application intelligente"}
            </button>
          ) : null}
        </div>

        <FeesTrackingToolbar
          data={data}
          filters={filters}
          statusView={statusView}
          onStatusViewToggle={setStatusView}
        />

        <p className={styles.meta}>
          {visibleRows.length} membre{visibleRows.length > 1 ? "s" : ""}
          {" · "}
          {statusViewMetaLabel(statusView)}
        </p>

        {visibleRows.length === 0 ? (
          <p className={styles.empty} role="status">
            {statusViewEmptyLabel(statusView)}
          </p>
        ) : (
          <FeesTrackingTable
            rows={visibleRows}
            tiers={data.season.tiers}
            selectedIds={selectedIds}
            busy={busy}
            busyMemberId={busyMemberId}
            readOnly={readOnly}
            onToggleAllVisible={toggleAllVisible}
            onToggleSelect={toggleSelect}
            onCorrect={openCorrectWithBusyCheck}
            onAidStatus={(row, aidId, status) =>
              void handleAidStatus(row, aidId, status)
            }
          />
        )}

        {!readOnly && selectedIds.size > 0 ? (
          <FeesTrackingSelectionBar
            selectedCount={selectedIds.size}
            busy={busy}
            busyBulk={busyBulk}
            payableSelectedCount={payableSelectedCount}
            tiers={data.season.tiers}
            onClearSelection={() => setSelectedIds(new Set())}
            onBulkTier={(tierId) => void applyBulkTier(tierId)}
            onRelanceMailto={() =>
              openRelanceMailto({
                data,
                clubName: club.name,
                selectedIds,
                showToast,
              })
            }
            onBulkMarkPaid={() => void handleBulkMarkPaid()}
          />
        ) : null}

        {correct.correctRow ? (
          <CorrectMemberFeeDialog
            clubId={club.id}
            seasonId={data.season.id}
            row={correct.correctRow}
            tiers={data.season.tiers}
            busy={correct.correctBusy}
            error={correct.correctError}
            onClose={correct.closeCorrect}
            onChangeTier={correct.correctChangeTier}
            onAdjustPaid={correct.correctAdjustPaid}
            onMarkPaid={correct.correctMarkPaid}
            onExonerate={correct.correctExonerate}
          />
        ) : null}
      </section>
    </>
  );
}
