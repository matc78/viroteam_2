"use client";

import { Suspense, useEffect, useState } from "react";
import { ActivationRosterPanel } from "@/components/dashboard/ActivationRosterPanel";
import { DashboardPageIntro } from "@/components/dashboard/DashboardPageIntro";
import { DashboardSkeleton } from "@/components/dashboard/DashboardSkeleton";
import { ImportQueryOpener } from "@/components/dashboard/ImportQueryOpener";
import { MemberDetailPanel } from "@/components/dashboard/MemberDetailPanel";
import { MembersPageDialogs } from "@/components/dashboard/MembersPageDialogs";
import { MembersTable } from "@/components/dashboard/MembersTable";
import {
  MembersTabsNav,
  type MembersTab,
} from "@/components/dashboard/MembersTabsNav";
import { ParentsTable } from "@/components/dashboard/ParentsTable";
import introStyles from "@/components/dashboard/DashboardPageIntro.module.css";
import transitionStyles from "@/components/dashboard/DashboardPageTransition.module.css";
import { useToast } from "@/components/ToastProvider";
import { canAddPlayerToTeam } from "@/lib/auth/bureauPermissions";
import { useBureauCapabilities } from "@/lib/auth/useBureauCapabilities";
import { canEditMemberLicense, isAdminMember } from "@/lib/auth/permissions";
import { useAsyncClubPageResource } from "@/components/common/useAsyncClubPageResource";
import {
  ClubListenSets,
  useClubRealtimeReload,
  useIsPortalRouteActive,
} from "@/lib/dashboard/useClubRealtimeReload";
import { useAuth } from "@/lib/firebase/AuthProvider";
import { useMobileLayout } from "@/lib/ui/useMobileLayout";
import type { AddMemberResult } from "@/lib/firebase/memberService";
import type { MemberImportReport } from "@/lib/members/membersCsv";
import {
  loadMembersPageData,
  type MemberRow,
  type MembersFilters,
} from "@/lib/members/membersView";
import { useMemberDetailActions } from "@/lib/members/useMemberDetailActions";
import { useMembersActionState } from "@/lib/members/useMembersActionState";
import { useMembersBulkActions } from "@/lib/members/useMembersBulkActions";
import { useMembersImport } from "@/lib/members/useMembersImport";
import { useMembersInvites } from "@/lib/members/useMembersInvites";
import { useMembersParents } from "@/lib/members/useMembersParents";
import { useMembersScope } from "@/lib/members/useMembersScope";

const DEFAULT_FILTERS: MembersFilters = {
  search: "",
  badge: "all",
  teamId: "all",
  registration: "all",
  feeStatus: "all",
};

/** Contenu page Membres branché sur Firestore. */
export function MembersPageClient() {
  const { activeClub, user } = useAuth();
  const isMobileLayout = useMobileLayout();
  const caps = useBureauCapabilities();
  // Import CSV : crée des fiches et les place dans les équipes ⇒ droits
  // membres et équipes. La colonne `role=admin` n'attribue le droit
  // Administrateur que si l'importateur est lui-même administrateur.
  const canImportMembers =
    caps.canManageMembers && caps.canManageTeams && !isMobileLayout;
  const { showToast } = useToast();
  const { data, loading, refreshing, error, reload, loadedClubId } =
    useAsyncClubPageResource(
      activeClub,
      (club) =>
        loadMembersPageData(club, { canListFees: caps.canViewFees }),
      [caps.canViewFees],
      "/members",
    );
  const membersActive = useIsPortalRouteActive(["/members"]);
  useClubRealtimeReload({
    clubId: activeClub?.id,
    collections: ClubListenSets.members,
    listenActiveMemberFees: true,
    onReload: reload,
    enabled: membersActive,
  });

  const [membersTab, setMembersTab] = useState<MembersTab>("roster");
  const [filters, setFilters] = useState<MembersFilters>(DEFAULT_FILTERS);
  const [selectedMemberId, setSelectedMemberId] = useState<string | null>(null);
  const [showAdd, setShowAdd] = useState(false);
  const [showImport, setShowImport] = useState(false);
  const [showInviteParent, setShowInviteParent] = useState(false);
  const [createdMember, setCreatedMember] = useState<AddMemberResult | null>(
    null,
  );
  const [importReport, setImportReport] = useState<MemberImportReport | null>(
    null,
  );

  // Actions partagées : busy / erreur / exécution standard.
  const {
    busy,
    actionError,
    setBusy,
    setActionError,
    resetActionError,
    runMemberAction,
  } = useMembersActionState();

  // Périmètre visible : équipes / membres selon les droits, filtres,
  // sélection, membre ouvert dans le panneau de détail.
  const {
    scopedMembers,
    scopedTeams,
    filteredRows,
    selectedIds,
    setSelectedIds,
    selectedInviteableCount,
    selectedMember,
    selectedIsCurrentUser,
    memberContactVisible,
  } = useMembersScope({
    activeClub,
    user,
    data,
    caps,
    filters,
    selectedMemberId,
  });

  useEffect(() => {
    if (!canImportMembers && showImport) setShowImport(false);
  }, [canImportMembers, showImport]);

  useEffect(() => {
    setFilters(DEFAULT_FILTERS);
    setSelectedMemberId(null);
    setShowAdd(false);
    setShowImport(false);
    setShowInviteParent(false);
    setCreatedMember(null);
    setImportReport(null);
    setMembersTab("roster");
    resetActionError();
  }, [activeClub?.id]);

  useEffect(() => {
    if (!caps.canManageMembers && membersTab === "parents") {
      setMembersTab("roster");
    }
  }, [caps.canManageMembers, membersTab]);

  // Invitations membres (copie, e-mail, envoi groupé).
  const { copyInviteMessage, emailInvite, handleSendInvitesForIds } =
    useMembersInvites({
      activeClub,
      data,
      setBusy,
      reload,
      runMemberAction,
    });

  // Import CSV des membres.
  const { handleImport } = useMembersImport({
    activeClub,
    user,
    data,
    canEditRights: caps.canEditRights,
    setBusy,
    setActionError,
    setImportReport,
    reload,
  });

  // Actions groupées sur la sélection (invitations, cotisations, export) —
  // la sélection elle-même vient de `useMembersScope`.
  const {
    toggleSelect,
    toggleSelectAllVisible,
    clearSelection,
    handleBulkSendInvites,
    handleBulkSetFeeStatus,
    handleBulkExport,
    handleExport,
  } = useMembersBulkActions({
    activeClub,
    data,
    filteredRows,
    selectedIds,
    setSelectedIds,
    sendInvitesForIds: handleSendInvitesForIds,
    reload,
    setBusy,
  });

  // Actions sur la fiche membre ouverte dans le panneau de détail.
  const {
    handleAddMember,
    handleSetSparring,
    handleSaveLicense,
    handleSavePendingProfile,
    handleChangePermissions,
    handleRemoveMember,
    handleExtendInvite,
    handleRegenerateInvite,
  } = useMemberDetailActions({
    activeClub,
    user,
    data,
    caps,
    selectedMember,
    selectedMemberId,
    setCreatedMember,
    setSelectedMemberId,
    reload,
    runMemberAction,
  });

  // Onglet Parents : chargement + actions.
  const {
    parentRows,
    filteredParents,
    parentInviteCandidates,
    parentFilters,
    setParentFilters,
    copyGuardianInvite,
    handleInviteParent,
    handleRevokeParent,
    handleChangeParentEmail,
    handleExtendParentInvite,
    handleRegenerateParentInvite,
  } = useMembersParents({
    activeClub,
    data,
    loadedClubId,
    canManageMembers: caps.canManageMembers,
    membersTab,
    showInviteParent,
    setShowInviteParent,
    reload,
    runMemberAction,
  });

  if (loading && !data) {
    return <DashboardSkeleton variant="members" />;
  }

  return (
    <>
      <div className={refreshing ? transitionStyles.refreshing : undefined}>
        <DashboardPageIntro
          eyebrow="Espace club"
          heading="Membres"
          lead={
            membersTab === "activation"
              ? `Suivez l’activation des comptes de ${activeClub?.name ?? "votre club"} : liés, à inviter, sans e-mail.`
              : membersTab === "roster"
                ? `Gérez les membres de ${activeClub?.name ?? "votre club"}, leurs licences et les invitations.`
                : `Suivez les invitations et parents connectés de ${activeClub?.name ?? "votre club"}.`
          }
          onRefresh={reload}
          refreshing={refreshing}
        />

        <MembersTabsNav
          tab={membersTab}
          canManageParents={caps.canManageMembers}
          onChange={setMembersTab}
        />

        {error ? (
          <p className={introStyles.lead} role="alert">
            {error}
          </p>
        ) : null}

        {data && membersTab === "activation" ? (
          <ActivationRosterPanel
            members={scopedMembers}
            busy={busy}
            canInviteActions={caps.canAddMember}
            onOpenMember={(member: MemberRow) => setSelectedMemberId(member.memberId)}
            onSendInvitesForIds={handleSendInvitesForIds}
          />
        ) : null}

        {data && membersTab === "roster" ? (
          <MembersTable
            rows={filteredRows}
            teams={scopedTeams}
            filters={filters}
            selectedMemberId={selectedMemberId}
            selectedIds={selectedIds}
            seasonLabel={data.seasonLabel}
            hasSeason={Boolean(data.seasonId)}
            bulkBusy={busy}
            inviteableSelectedCount={selectedInviteableCount}
            canAddMember={caps.canAddMember}
            canImportMembers={canImportMembers}
            canSelectRows={caps.isStaff}
            canInviteActions={caps.canAddMember}
            showFeeBulkActions={caps.canManageFees}
            canSeeContact={memberContactVisible}
            onFiltersChange={setFilters}
            onSelectMember={setSelectedMemberId}
            onToggleSelect={toggleSelect}
            onToggleSelectAll={toggleSelectAllVisible}
            onClearSelection={clearSelection}
            onBulkSendInvites={() => {
              void handleBulkSendInvites();
            }}
            onBulkSetFeeStatus={(status) => {
              void handleBulkSetFeeStatus(status);
            }}
            onBulkExport={handleBulkExport}
            onCopyInvite={(member) => {
              if (!activeClub || !member.pendingInviteCode) return;
              void copyInviteMessage({
                clubName: activeClub.name,
                code: member.pendingInviteCode,
              });
            }}
            onEmailInvite={(member) =>
              emailInvite({ memberId: member.memberId })
            }
            onRegenerateInvite={(member) => {
              void handleRegenerateInvite(member.memberId);
            }}
            onAddClick={() => {
              setCreatedMember(null);
              setActionError(null);
              setShowAdd(true);
            }}
            onImportClick={() => {
              setImportReport(null);
              setActionError(null);
              setShowImport(true);
            }}
            onExportClick={handleExport}
          />
        ) : null}

        {data &&
        membersTab === "parents" &&
        caps.canManageMembers &&
        !parentRows ? (
          <DashboardSkeleton variant="members" />
        ) : null}

        {data &&
        membersTab === "parents" &&
        caps.canManageMembers &&
        parentRows ? (
          <ParentsTable
            rows={filteredParents}
            filters={parentFilters}
            busy={busy}
            onFiltersChange={setParentFilters}
            onInviteClick={() => {
              setActionError(null);
              setShowInviteParent(true);
            }}
            onSelectRosterMember={(memberId) => {
              setMembersTab("roster");
              setSelectedMemberId(memberId);
            }}
            onRevoke={(row, childMemberId) => {
              void handleRevokeParent(row, childMemberId);
            }}
            onChangeEmail={(row, childMemberId, email) => {
              void handleChangeParentEmail(row, childMemberId, email);
            }}
            onCopyInvite={(row) => {
              void copyGuardianInvite(row);
            }}
            onExtendInvite={(row, childMemberId) => {
              void handleExtendParentInvite(row, childMemberId);
            }}
            onRegenerateInvite={(row, childMemberId) => {
              void handleRegenerateParentInvite(row, childMemberId);
            }}
          />
        ) : null}

      </div>

      {selectedMember &&
      activeClub &&
      (membersTab === "roster" || membersTab === "activation") ? (
        <MemberDetailPanel
          clubId={activeClub.id}
          member={selectedMember}
          busy={busy}
          error={actionError}
          canSeeContact={memberContactVisible(selectedMember)}
          canEditMember={caps.canAddMember}
          canEditLicense={canEditMemberLicense(
            caps.access,
            selectedMember.teamIds,
          )}
          canEditRights={caps.canEditRights && !selectedIsCurrentUser}
          isOwnProfile={selectedIsCurrentUser}
          canRemoveMember={
            caps.canManageMembers &&
            !selectedIsCurrentUser &&
            (!isAdminMember(selectedMember) || caps.isClubAdmin)
          }
          canManageParents={caps.canManageMembers}
          canToggleSparring={(teamId) =>
            canAddPlayerToTeam(caps.access, teamId)
          }
          onSetSparring={handleSetSparring}
          onClose={() => {
            setSelectedMemberId(null);
            setActionError(null);
          }}
          onSaveProfile={handleSavePendingProfile}
          onSaveLicense={handleSaveLicense}
          onChangePermissions={handleChangePermissions}
          onCopyInvite={() => {
            if (!activeClub || !selectedMember.pendingInviteCode) return;
            void copyInviteMessage({
              clubName: activeClub.name,
              code: selectedMember.pendingInviteCode,
            });
          }}
          onEmailInvite={() =>
            emailInvite({ memberId: selectedMember.memberId })
          }
          onExtendInvite={handleExtendInvite}
          onRegenerateInvite={() => handleRegenerateInvite()}
          onRemove={handleRemoveMember}
          onParentsChanged={() => reload()}
        />
      ) : null}

      <Suspense fallback={null}>
        <ImportQueryOpener
          clubId={
            data && activeClub && loadedClubId === activeClub.id
              ? activeClub.id
              : null
          }
          canImport={canImportMembers}
          onOpen={() => setShowImport(true)}
          onUnavailable={() =>
            showToast(
              "L’import d’une liste de membres se fait sur ordinateur.",
            )
          }
        />
      </Suspense>

      <MembersPageDialogs
        busy={busy}
        actionError={actionError}
        canAdd={caps.canAddMember}
        canImport={canImportMembers}
        canManageParents={caps.canManageMembers}
        showAdd={showAdd}
        showImport={showImport}
        showInviteParent={showInviteParent}
        hasData={Boolean(data)}
        club={activeClub}
        members={data?.members ?? []}
        teams={data?.teams ?? []}
        createdMember={createdMember}
        importReport={importReport}
        parentInviteCandidates={parentInviteCandidates}
        onCloseAdd={() => {
          setShowAdd(false);
          setCreatedMember(null);
          setActionError(null);
        }}
        onCloseImport={() => {
          setShowImport(false);
          setImportReport(null);
          setActionError(null);
        }}
        onCloseInviteParent={() => {
          setShowInviteParent(false);
          setActionError(null);
        }}
        onSubmitAdd={handleAddMember}
        onImport={handleImport}
        onSubmitInviteParent={handleInviteParent}
        onCopyInviteCreated={() => {
          if (!activeClub || !createdMember) return;
          void copyInviteMessage({
            clubName: activeClub.name,
            code: createdMember.invitation.code,
          });
        }}
        onEmailInviteCreated={async () => {
          if (!createdMember) return false;
          return emailInvite({ memberId: createdMember.member.memberId });
        }}
      />
    </>
  );
}
