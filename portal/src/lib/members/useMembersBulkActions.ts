"use client";

import type { Dispatch, SetStateAction } from "react";
import { useToast } from "@/components/ToastProvider";
import type { ClubRecord } from "@/lib/firebase/clubService";
import { MemberFeeStatuses } from "@/lib/firebase/constants";
import { applyMemberFeeChanges } from "@/lib/firebase/feeService";
import {
  downloadTextFile,
  exportMembersToCsv,
} from "@/lib/members/membersCsv";
import {
  feeStatusLabel,
  isMemberInviteEmailEligible,
  type MemberRow,
  type MembersPageData,
} from "@/lib/members/membersView";

/**
 * Actions groupées sur les lignes sélectionnées du tableau membres : envoi
 * d’invitations, statut de cotisation, export CSV de la sélection et export
 * complet. La sélection elle-même vit dans `useMembersScope`.
 */
export function useMembersBulkActions({
  activeClub,
  data,
  filteredRows,
  selectedIds,
  setSelectedIds,
  sendInvitesForIds,
  reload,
  setBusy,
}: {
  activeClub: ClubRecord | null;
  data: MembersPageData | null;
  /** Lignes filtrées affichées (source du « tout sélectionner » et de l’export). */
  filteredRows: MemberRow[];
  /** Identifiants sélectionnés (état géré par `useMembersScope`). */
  selectedIds: Set<string>;
  setSelectedIds: Dispatch<SetStateAction<Set<string>>>;
  /** Envoi groupé d’invitations (hook `useMembersInvites`). */
  sendInvitesForIds: (memberIds: string[]) => Promise<void>;
  reload: () => void;
  setBusy: (busy: boolean) => void;
}) {
  const { showToast } = useToast();

  function handleExport() {
    const csv = exportMembersToCsv(filteredRows);
    const slug = (activeClub?.name ?? "club")
      .toLowerCase()
      .replace(/[^a-z0-9]+/gi, "-")
      .replace(/^-|-$/g, "");
    downloadTextFile({
      filename: `membres-${slug || "club"}.csv`,
      content: csv,
    });
    showToast("Export CSV téléchargé.", "success");
  }

  function toggleSelect(memberId: string) {
    setSelectedIds((current) => {
      const next = new Set(current);
      if (next.has(memberId)) next.delete(memberId);
      else next.add(memberId);
      return next;
    });
  }

  function toggleSelectAllVisible() {
    setSelectedIds((current) => {
      const visibleIds = filteredRows.map((row) => row.memberId);
      const allSelected =
        visibleIds.length > 0 &&
        visibleIds.every((memberId) => current.has(memberId));
      const next = new Set(current);
      if (allSelected) {
        for (const memberId of visibleIds) next.delete(memberId);
      } else {
        for (const memberId of visibleIds) next.add(memberId);
      }
      return next;
    });
  }

  function clearSelection() {
    setSelectedIds(new Set());
  }

  function selectedMemberRows() {
    if (!data) return [];
    return data.members.filter((member) => selectedIds.has(member.memberId));
  }

  async function handleBulkSendInvites() {
    const inviteableIds = selectedMemberRows()
      .filter((row) => isMemberInviteEmailEligible(row))
      .map((row) => row.memberId);
    await sendInvitesForIds(inviteableIds);
  }

  async function handleBulkSetFeeStatus(status: string) {
    if (!activeClub || !data?.seasonId) {
      showToast("Aucune saison de cotisation active.", "error");
      return;
    }
    if (
      status !== MemberFeeStatuses.aPayer &&
      status !== MemberFeeStatuses.exonere
    ) {
      return;
    }

    const selectedRows = selectedMemberRows();
    if (selectedRows.length === 0) return;

    const confirmed = window.confirm(
      `Passer ${selectedRows.length} cotisation${selectedRows.length > 1 ? "s" : ""} à « ${feeStatusLabel(status)} » ?`,
    );
    if (!confirmed) return;

    setBusy(true);
    try {
      await applyMemberFeeChanges({
        clubId: activeClub.id,
        seasonId: data.seasonId,
        changes: selectedRows.map((member) => ({
          memberId: member.memberId,
          memberDisplayName: member.displayName,
          status,
          feeExists: member.feeStatus !== null,
        })),
      });
      showToast(
        `Cotisations : ${selectedRows.length} mise${selectedRows.length > 1 ? "s" : ""} à jour.`,
        "success",
      );
      clearSelection();
      reload();
    } catch (err: unknown) {
      showToast(
        err instanceof Error
          ? err.message
          : "Mise à jour groupée des cotisations impossible.",
        "error",
      );
    } finally {
      setBusy(false);
    }
  }

  function handleBulkExport() {
    const rows = selectedMemberRows();
    if (rows.length === 0) return;
    const csv = exportMembersToCsv(rows);
    const slug = (activeClub?.name ?? "club")
      .toLowerCase()
      .replace(/[^a-z0-9]+/gi, "-")
      .replace(/^-|-$/g, "");
    downloadTextFile({
      filename: `membres-selection-${slug || "club"}.csv`,
      content: csv,
    });
    showToast("Export de la sélection téléchargé.", "success");
  }

  return {
    selectedIds,
    toggleSelect,
    toggleSelectAllVisible,
    clearSelection,
    selectedMemberRows,
    handleBulkSendInvites,
    handleBulkSetFeeStatus,
    handleBulkExport,
    handleExport,
  };
}
