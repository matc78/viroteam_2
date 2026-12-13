"use client";

import { useEffect, useMemo, useState } from "react";
import { useToast } from "@/components/ToastProvider";
import type { MembersTab } from "@/components/dashboard/MembersTabsNav";
import type { ClubRecord } from "@/lib/firebase/clubService";
import { useAsyncClubResource } from "@/lib/dashboard/useAsyncClubResource";
import {
  extendMemberGuardianInvite,
  inviteMemberGuardian,
  regenerateMemberGuardianInvite,
  revokeMemberGuardian,
  updateMemberGuardianInviteEmail,
} from "@/lib/firebase/guardianService";
import {
  buildGuardianInviteMessage,
  filterParentRows,
  listClubParentRows,
  membersWithoutParent,
  type ClubParentRow,
  type ParentsFilters,
} from "@/lib/members/parentsView";
import type { MembersPageData } from "@/lib/members/membersView";
import type { RunMemberAction } from "@/lib/members/useMembersActionState";

const DEFAULT_PARENT_FILTERS: ParentsFilters = {
  search: "",
  status: "all",
};

/**
 * Onglet Parents : chargement des lignes parents (une requête guardians par
 * membre, chargées seulement quand l’onglet ou l’invitation parent est
 * ouvert), filtres, candidats à l’invitation, et actions parent
 * (invitation, révocation, e-mail, prolongation, renvoi de code).
 */
export function useMembersParents({
  activeClub,
  data,
  loadedClubId,
  canManageMembers,
  membersTab,
  showInviteParent,
  setShowInviteParent,
  reload,
  runMemberAction,
}: {
  activeClub: ClubRecord | null;
  data: MembersPageData | null;
  /** Club pour lequel les données membres sont chargées (page). */
  loadedClubId: string | null;
  canManageMembers: boolean;
  membersTab: MembersTab;
  showInviteParent: boolean;
  setShowInviteParent: (show: boolean) => void;
  reload: () => void;
  runMemberAction: RunMemberAction;
}) {
  const { showToast } = useToast();
  const [parentFilters, setParentFilters] = useState<ParentsFilters>(
    DEFAULT_PARENT_FILTERS,
  );

  useEffect(() => {
    setParentFilters(DEFAULT_PARENT_FILTERS);
  }, [activeClub?.id]);

  // Parents : une requête guardians par membre → chargés seulement quand
  // l’onglet Parents ou l’invitation parent est ouvert, puis à chaque reload.
  const parentsWanted =
    canManageMembers && (membersTab === "parents" || showInviteParent);
  // Club pour lequel les parents ont été demandés (reste chargé ensuite).
  const [parentsRequestedClubId, setParentsRequestedClubId] = useState<
    string | null
  >(null);
  useEffect(() => {
    if (parentsWanted && activeClub) setParentsRequestedClubId(activeClub.id);
  }, [parentsWanted, activeClub]);
  const parentsRequested =
    activeClub !== null && parentsRequestedClubId === activeClub.id;
  // Membres du club actif seulement — évite liste vide / données du club précédent.
  const membersReadyForParents =
    Boolean(data) &&
    loadedClubId !== null &&
    loadedClubId === activeClub?.id;
  const [membersVersion, setMembersVersion] = useState(0);
  useEffect(() => {
    setMembersVersion(0);
  }, [activeClub?.id]);
  useEffect(() => {
    if (membersReadyForParents) {
      setMembersVersion((version) => version + 1);
    }
  }, [data, membersReadyForParents]);
  const parentsResource = useAsyncClubResource(
    parentsRequested && membersReadyForParents && membersVersion > 0
      ? activeClub
      : null,
    (club) =>
      listClubParentRows(club.id, data!.members).catch(
        () => [] as ClubParentRow[],
      ),
    [membersVersion],
  );
  const parentRows = parentsResource.data;

  const filteredParents = useMemo(
    () => filterParentRows(parentRows ?? [], parentFilters),
    [parentRows, parentFilters],
  );

  const parentInviteCandidates = useMemo(
    () => membersWithoutParent(data?.members ?? [], parentRows ?? []),
    [data?.members, parentRows],
  );

  async function copyGuardianInvite(row: ClubParentRow) {
    if (!activeClub || !row.primaryInvitationCode) return;
    const message = buildGuardianInviteMessage({
      clubName: activeClub.name,
      code: row.primaryInvitationCode,
      childName: row.children[0]?.displayName,
    });
    try {
      await navigator.clipboard.writeText(message);
      showToast("Message d’invitation parent copié.", "success");
    } catch {
      showToast("Impossible de copier dans le presse-papiers.", "error");
    }
  }

  async function handleInviteParent(input: {
    memberId: string;
    email: string;
  }) {
    if (!activeClub) return;
    await runMemberAction(
      async () => {
        const result = await inviteMemberGuardian({
          clubId: activeClub.id,
          memberId: input.memberId,
          email: input.email,
        });
        showToast(`Parent invité · code ${result.code}`, "success");
        setShowInviteParent(false);
        reload();
      },
      {
        errorFallback: "Invitation parent impossible.",
        surfaceErrorInPanel: true,
      },
    );
  }

  async function handleRevokeParent(row: ClubParentRow, childMemberId: string) {
    if (!activeClub) return;
    const child = row.children.find((c) => c.memberId === childMemberId);
    await runMemberAction(
      async () => {
        await revokeMemberGuardian({
          clubId: activeClub.id,
          memberId: childMemberId,
          parentUid: child?.parentUid ?? row.parentUid,
        });
        reload();
      },
      {
        successMessage: "Parent révoqué.",
        errorFallback: "Révocation impossible.",
        surfaceErrorInPanel: false,
      },
    );
  }

  async function handleChangeParentEmail(
    row: ClubParentRow,
    childMemberId: string,
    email: string,
  ) {
    if (!activeClub) return;
    const child = row.children.find((c) => c.memberId === childMemberId);
    await runMemberAction(
      async () => {
        await updateMemberGuardianInviteEmail({
          clubId: activeClub.id,
          memberId: childMemberId,
          email,
          invitationId: child?.invitationId ?? undefined,
        });
        reload();
      },
      {
        successMessage: "E-mail mis à jour.",
        errorFallback: "Changement d’e-mail impossible.",
        surfaceErrorInPanel: false,
      },
    );
  }

  async function handleExtendParentInvite(
    row: ClubParentRow,
    childMemberId: string,
  ) {
    if (!activeClub) return;
    const child = row.children.find((c) => c.memberId === childMemberId);
    await runMemberAction(
      async () => {
        const result = await extendMemberGuardianInvite({
          clubId: activeClub.id,
          memberId: childMemberId,
          invitationId: child?.invitationId ?? undefined,
        });
        showToast(
          `Invitation prolongée jusqu’au ${result.expiresAt.toLocaleDateString("fr-FR")}.`,
          "success",
        );
        reload();
      },
      {
        errorFallback: "Prolongation impossible.",
        surfaceErrorInPanel: false,
      },
    );
  }

  async function handleRegenerateParentInvite(
    row: ClubParentRow,
    childMemberId: string,
  ) {
    if (!activeClub) return;
    const child = row.children.find((c) => c.memberId === childMemberId);
    await runMemberAction(
      async () => {
        const result = await regenerateMemberGuardianInvite({
          clubId: activeClub.id,
          memberId: childMemberId,
          invitationId: child?.invitationId ?? undefined,
        });
        showToast(`Nouveau code : ${result.code}`, "success");
        reload();
      },
      {
        errorFallback: "Renvoi impossible.",
        surfaceErrorInPanel: false,
      },
    );
  }

  return {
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
  };
}
