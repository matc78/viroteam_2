"use client";

import { useEffect, useMemo, useState } from "react";
import type { User } from "firebase/auth";
import { isCurrentUserMember } from "@/components/dashboard/YouChip";
import {
  type BureauCapabilities,
  canSeeMemberContact,
  membersVisibleToViewer,
  teamsVisibleToViewer,
} from "@/lib/auth/bureauPermissions";
import type { ClubRecord } from "@/lib/firebase/clubService";
import {
  filterMemberRows,
  isMemberInviteEmailEligible,
  type MemberRow,
  type MembersFilters,
  type MembersPageData,
} from "@/lib/members/membersView";

/**
 * Périmètre visible du viewer sur la page Membres : équipes et membres
 * visibles selon ses droits, lignes filtrées, membre sélectionné dans le
 * panneau de détail, éligibilité à l’invitation e-mail et visibilité des
 * coordonnées. La sélection de lignes vit ici (remise à zéro au changement
 * de club).
 */
export function useMembersScope({
  activeClub,
  user,
  data,
  caps,
  filters,
  selectedMemberId,
}: {
  activeClub: ClubRecord | null;
  user: User | null;
  data: MembersPageData | null;
  caps: BureauCapabilities;
  filters: MembersFilters;
  /** Membre ouvert dans le panneau de détail (null si aucun). */
  selectedMemberId: string | null;
}) {
  const [selectedIds, setSelectedIds] = useState<Set<string>>(new Set());

  useEffect(() => {
    setSelectedIds(new Set());
  }, [activeClub?.id]);

  const scopedTeams = useMemo(() => {
    if (!data) return [];
    return teamsVisibleToViewer({
      caps,
      uid: user?.uid ?? null,
      teams: data.teams,
    });
  }, [data, caps, user?.uid]);

  const scopedMembers = useMemo(() => {
    if (!data) return [] as MemberRow[];
    return membersVisibleToViewer({
      caps,
      uid: user?.uid ?? null,
      teams: data.teams,
      members: data.members,
    });
  }, [data, caps, user?.uid]);

  const filteredRows = useMemo(
    () => filterMemberRows(scopedMembers, filters),
    [scopedMembers, filters],
  );

  const selectedInviteableCount = useMemo(
    () =>
      scopedMembers.filter(
        (row) =>
          selectedIds.has(row.memberId) && isMemberInviteEmailEligible(row),
      ).length,
    [scopedMembers, selectedIds],
  );

  const selectedMember = useMemo(
    () =>
      scopedMembers.find((member) => member.memberId === selectedMemberId) ??
      null,
    [scopedMembers, selectedMemberId],
  );
  const selectedIsCurrentUser =
    selectedMember !== null && isCurrentUserMember(selectedMember, user?.uid);

  function memberContactVisible(member: { memberId: string }): boolean {
    return canSeeMemberContact({
      caps,
      viewerUid: user?.uid ?? null,
      target: { memberId: member.memberId },
      teams: data?.teams ?? [],
    });
  }

  return {
    /** Membres visibles selon les droits du viewer (onglet Activation). */
    scopedMembers,
    scopedTeams,
    filteredRows,
    selectedIds,
    setSelectedIds,
    selectedInviteableCount,
    selectedMember,
    selectedIsCurrentUser,
    memberContactVisible,
  };
}
