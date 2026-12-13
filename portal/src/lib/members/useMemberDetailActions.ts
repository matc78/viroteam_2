"use client";

import type { User } from "firebase/auth";
import { useToast } from "@/components/ToastProvider";
import { isCurrentUserMember } from "@/components/dashboard/YouChip";
import { canAddPlayerToTeam } from "@/lib/auth/bureauPermissions";
import type { BureauCapabilities } from "@/lib/auth/bureauPermissions";
import {
  type ClubPermission,
} from "@/lib/auth/permissions";
import { permissionsCopy } from "@/lib/copy/permissionsCopy";
import type { ClubRecord } from "@/lib/firebase/clubService";
import {
  type AddMemberResult,
  addMemberWithInvitation,
  extendMemberInvitation,
  regenerateMemberInvitation,
  removeMember,
  updateMemberLicense,
  updateMemberPermissions,
  updatePendingMemberProfile,
} from "@/lib/firebase/memberService";
import { setTeamPlayerSparring } from "@/lib/firebase/teamService";
import {
  type MemberRow,
  type MembersPageData,
} from "@/lib/members/membersView";
import type { RunMemberAction } from "@/lib/members/useMembersActionState";

/**
 * Actions sur une fiche membre : ajout avec invitation, sparring, licence,
 * identité d’un membre en attente, droits, suppression, prolongation et
 * régénération du code d’invitation.
 */
export function useMemberDetailActions({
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
}: {
  activeClub: ClubRecord | null;
  user: User | null;
  data: MembersPageData | null;
  caps: BureauCapabilities;
  /** Membre ouvert dans le panneau de détail (null si aucun). */
  selectedMember: MemberRow | null;
  selectedMemberId: string | null;
  setCreatedMember: (result: AddMemberResult | null) => void;
  setSelectedMemberId: (memberId: string | null) => void;
  reload: () => void;
  runMemberAction: RunMemberAction;
}) {
  const { showToast } = useToast();

  async function handleAddMember(input: {
    firstName: string;
    lastName: string;
    email: string;
  }) {
    if (!activeClub || !user) return;
    await runMemberAction(
      async () => {
        const result = await addMemberWithInvitation({
          clubId: activeClub.id,
          firstName: input.firstName,
          lastName: input.lastName,
          sentByUid: user.uid,
          club: activeClub,
          email: input.email,
        });
        setCreatedMember(result);
        reload();
      },
      { errorFallback: "Ajout impossible." },
    );
  }

  /** Passe le membre sélectionné sparring de [teamId] ou le repasse joueur. */
  async function handleSetSparring(teamId: string, sparring: boolean) {
    if (!activeClub || !selectedMember) return;
    if (!canAddPlayerToTeam(caps.access, teamId)) return;
    await runMemberAction(
      async () => {
        await setTeamPlayerSparring({
          clubId: activeClub.id,
          teamId,
          memberId: selectedMember.memberId,
          sparring,
        });
        reload();
      },
      {
        successMessage: sparring
          ? "Passé en sparring : plus convoqué d’office aux matchs."
          : "De retour joueur : reconvoqué aux matchs à venir.",
        errorFallback: "Changement du statut sparring impossible.",
      },
    );
  }

  async function handleSaveLicense(license: string) {
    if (!activeClub || !selectedMember) return;
    await runMemberAction(
      async () => {
        await updateMemberLicense({
          clubId: activeClub.id,
          memberId: selectedMember.memberId,
          license,
        });
        reload();
      },
      {
        successMessage: "Licence enregistrée.",
        errorFallback: "Licence non enregistrée.",
      },
    );
  }

  async function handleSavePendingProfile(input: {
    firstName: string;
    lastName: string;
    email: string;
  }) {
    if (!activeClub || !selectedMember) return;
    await runMemberAction(
      async () => {
        await updatePendingMemberProfile({
          clubId: activeClub.id,
          memberId: selectedMember.memberId,
          firstName: input.firstName,
          lastName: input.lastName,
          email: input.email,
        });
        reload();
      },
      {
        successMessage: "Identité mise à jour.",
        errorFallback: "Identité non enregistrée.",
      },
    );
  }

  async function handleChangePermissions(permissions: ClubPermission[]) {
    if (!activeClub || !selectedMember) return;
    if (isCurrentUserMember(selectedMember, user?.uid)) {
      showToast(permissionsCopy.cannotChangeOwnRights, "error");
      return;
    }
    await runMemberAction(
      async () => {
        await updateMemberPermissions({
          clubId: activeClub.id,
          memberId: selectedMember.memberId,
          permissions,
        });
        reload();
      },
      {
        successMessage: "Droits mis à jour.",
        errorFallback: permissionsCopy.updateFailed,
      },
    );
  }

  async function handleRemoveMember() {
    if (!activeClub || !selectedMember) return;
    await runMemberAction(
      async () => {
        await removeMember({
          clubId: activeClub.id,
          memberId: selectedMember.memberId,
        });
        setSelectedMemberId(null);
        reload();
      },
      {
        successMessage: "Membre supprimé.",
        errorFallback: "Suppression impossible.",
      },
    );
  }

  async function handleExtendInvite() {
    if (!activeClub || !selectedMember) return;
    await runMemberAction(
      async () => {
        const result = await extendMemberInvitation({
          clubId: activeClub.id,
          memberId: selectedMember.memberId,
        });
        showToast(
          `Invitation prolongée jusqu’au ${result.expiresAt.toLocaleDateString("fr-FR")}.`,
          "success",
        );
        reload();
      },
      { errorFallback: "Prolongation impossible." },
    );
  }

  async function handleRegenerateInvite(memberId?: string) {
    const targetMemberId = memberId ?? selectedMember?.memberId;
    if (!activeClub || !targetMemberId || !user) return;
    const targetMember =
      data?.members.find((member) => member.memberId === targetMemberId) ??
      selectedMember;
    const inDetailPanel = selectedMemberId === targetMemberId;

    await runMemberAction(
      async () => {
        const result = await regenerateMemberInvitation({
          clubId: activeClub.id,
          memberId: targetMemberId,
          sentByUid: user.uid,
          club: activeClub,
        });
        showToast(
          targetMember?.pendingInviteCode
            ? `Nouveau code : ${result.code}`
            : `Code créé : ${result.code}`,
          "success",
        );
        reload();
      },
      {
        errorFallback: "Création du code impossible.",
        surfaceErrorInPanel: inDetailPanel,
      },
    );
  }

  return {
    handleAddMember,
    handleSetSparring,
    handleSaveLicense,
    handleSavePendingProfile,
    handleChangePermissions,
    handleRemoveMember,
    handleExtendInvite,
    handleRegenerateInvite,
  };
}
