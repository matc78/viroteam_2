"use client";

import { AddMemberDialog } from "@/components/dashboard/AddMemberDialog";
import { ImportMembersDialog } from "@/components/dashboard/ImportMembersDialog";
import { InviteParentDialog } from "@/components/dashboard/InviteParentDialog";
import type { ClubRecord } from "@/lib/firebase/clubService";
import type { AddMemberResult, ClubMemberRecord } from "@/lib/firebase/memberService";
import {
  type MemberImportReport,
  type MembersImportPlan,
} from "@/lib/members/membersCsv";
import type { MembersPageData } from "@/lib/members/membersView";

/**
 * Dialogues de la page Membres : ajout de membre, import CSV, invitation
 * parent. Chaque dialogue est rendu si son état d’ouverture et son droit
 * le permettent ; les callbacks sont déjà câblés par la page.
 */
export function MembersPageDialogs({
  busy,
  actionError,
  canAdd,
  canImport,
  canManageParents,
  showAdd,
  showImport,
  showInviteParent,
  hasData,
  club,
  members,
  teams,
  createdMember,
  importReport,
  parentInviteCandidates,
  onCloseAdd,
  onCloseImport,
  onCloseInviteParent,
  onSubmitAdd,
  onImport,
  onSubmitInviteParent,
  onCopyInviteCreated,
  onEmailInviteCreated,
}: {
  busy: boolean;
  actionError: string | null;
  /** Droit d’ajouter un membre (dialogue Ajout). */
  canAdd: boolean;
  /** Droit + écran adaptés à l’import CSV. */
  canImport: boolean;
  /** Droit de gérer les parents (dialogue Invitation parent). */
  canManageParents: boolean;
  showAdd: boolean;
  showImport: boolean;
  showInviteParent: boolean;
  /** Données membres du club chargées (requis pour l’import). */
  hasData: boolean;
  club: ClubRecord | null;
  members: MembersPageData["members"];
  teams: MembersPageData["teams"];
  createdMember: AddMemberResult | null;
  importReport: MemberImportReport | null;
  parentInviteCandidates: ClubMemberRecord[];
  onCloseAdd: () => void;
  onCloseImport: () => void;
  onCloseInviteParent: () => void;
  onSubmitAdd: (input: {
    firstName: string;
    lastName: string;
    email: string;
  }) => Promise<void>;
  onImport: (
    plan: MembersImportPlan,
    meta: { sendInvites: boolean },
  ) => Promise<void>;
  onSubmitInviteParent: (input: {
    memberId: string;
    email: string;
  }) => Promise<void>;
  /** Copie le code d’invitation du membre venant d’être créé. */
  onCopyInviteCreated: () => void;
  /** Envoie l’e-mail d’invitation du membre venant d’être créé. */
  onEmailInviteCreated: () => Promise<boolean>;
}) {
  return (
    <>
      {showAdd && canAdd ? (
        <AddMemberDialog
          busy={busy}
          error={actionError}
          created={createdMember}
          onClose={onCloseAdd}
          onSubmit={onSubmitAdd}
          onCopyInvite={onCopyInviteCreated}
          onEmailInvite={onEmailInviteCreated}
        />
      ) : null}

      {showImport && hasData && club && canImport ? (
        <ImportMembersDialog
          sport={club.sport}
          existingMembers={members}
          teams={teams}
          busy={busy}
          error={actionError}
          report={importReport}
          onClose={onCloseImport}
          onImport={onImport}
        />
      ) : null}

      {showInviteParent && canManageParents ? (
        <InviteParentDialog
          busy={busy}
          error={actionError}
          candidates={parentInviteCandidates}
          onClose={onCloseInviteParent}
          onSubmit={onSubmitInviteParent}
        />
      ) : null}
    </>
  );
}
