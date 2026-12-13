"use client";

import { useEffect, useState, type FormEvent } from "react";
import { licenseError } from "@/lib/format/personDataFormat";
import { isMemberInviteValid } from "@/lib/firebase/memberService";
import type { ClubPermission } from "@/lib/auth/permissions";
import { useAuth } from "@/lib/firebase/AuthProvider";
import type { MemberRow } from "@/lib/members/membersView";
import { FadeScrollArea } from "@/components/dashboard/FadeScrollArea";
import { useDialogA11y } from "@/lib/ui/useDialogA11y";
import panelStyles from "./DashboardPanel.module.css";
import dialogStyles from "./DashboardDialog.module.css";
import { SettingRows, ToggleRow } from "@/components/ui/ToggleRow";
import { useMemberDetailGuardian } from "./useMemberDetailGuardian";
import { useMemberProfileEdit } from "./useMemberProfileEdit";
import { MemberDetailHeader } from "./MemberDetailHeader";
import { MemberDetailStatusSection } from "./MemberDetailStatusSection";
import { MemberDetailAccessSection } from "./MemberDetailAccessSection";
import { MemberDetailAdminSection } from "./MemberDetailAdminSection";
import { MemberDetailDangerSection } from "./MemberDetailDangerSection";
import styles from "./MemberDetailPanel.module.css";

/** Props du panneau détail membre. */
type MemberDetailPanelProps = {
  clubId: string;
  member: MemberRow;
  busy: boolean;
  error: string | null;
  /** Affiche l’e-mail (sinon masqué). */
  canSeeContact?: boolean;
  /** Édition profil / invitations. */
  canEditMember?: boolean;
  /** Édition de la licence (`canEditMemberLicense`). */
  canEditLicense?: boolean;
  /** Attribuer des droits (droit Administrateur, jamais sur sa propre fiche). */
  canEditRights?: boolean;
  /** Fiche du compte connecté : ses droits restent visibles, non modifiables. */
  isOwnProfile?: boolean;
  /** Retirer un admin exige le droit Administrateur. */
  canRemoveMember?: boolean;
  canManageParents?: boolean;
  /** Bascule sparring possible sur cette équipe (droit d’ajout de joueurs). */
  canToggleSparring?: (teamId: string) => boolean;
  onSetSparring?: (teamId: string, sparring: boolean) => Promise<void>;
  onClose: () => void;
  onSaveProfile: (input: {
    firstName: string;
    lastName: string;
    email: string;
  }) => Promise<void>;
  onSaveLicense: (license: string) => Promise<void>;
  onChangePermissions: (permissions: ClubPermission[]) => Promise<void>;
  onCopyInvite: () => void;
  onEmailInvite: () => Promise<boolean>;
  onExtendInvite: () => Promise<void>;
  onRegenerateInvite: () => Promise<void>;
  onRemove: () => Promise<void>;
  /** Après mutation parent (invite / révocation) pour rafraîchir l’onglet Parents. */
  onParentsChanged?: () => void;
};

/** Fiche membre : Statut, Accès, Admin, Danger. */
export function MemberDetailPanel({
  clubId,
  member,
  busy,
  error,
  canSeeContact = false,
  canEditMember = false,
  canEditLicense = false,
  canEditRights = false,
  isOwnProfile = false,
  canRemoveMember = false,
  canManageParents = false,
  canToggleSparring,
  onSetSparring,
  onClose,
  onSaveProfile,
  onSaveLicense,
  onChangePermissions,
  onCopyInvite,
  onEmailInvite,
  onExtendInvite,
  onRegenerateInvite,
  onRemove,
  onParentsChanged,
}: MemberDetailPanelProps) {
  const { activeClub } = useAuth();
  const isTeamCoach = member.coachTeamIds.length > 0;
  const coachedTeamNames = member.teamLabels
    .filter((label) => label.includes("(coach"))
    .map((label) => label.replace(/\s*\([^)]*\)$/, "").trim());
  const [license, setLicense] = useState(member.license);
  const [confirmRemove, setConfirmRemove] = useState(false);

  useEffect(() => {
    setLicense(member.license);
    setConfirmRemove(false);
  }, [
    member.memberId,
    member.firstName,
    member.lastName,
    member.email,
    member.license,
  ]);

  const {
    guardian,
    guardianEmail,
    setGuardianEmail,
    guardianBusy,
    guardianError,
    handleInviteParent,
    handleRevokeParent,
  } = useMemberDetailGuardian({
    clubId,
    memberId: member.memberId,
    canManageParents,
    onParentsChanged,
  });

  const {
    firstName,
    setFirstName,
    lastName,
    setLastName,
    email,
    setEmail,
    profileError,
    setProfileError,
    editingName,
    editingEmail,
    startEditingName,
    cancelEditingName,
    startEditingEmail,
    cancelEditingEmail,
    handleNameSubmit,
    handleEmailSubmit,
  } = useMemberProfileEdit({
    member,
    busy,
    guardianBusy,
    canEditMember,
    canSeeContact,
    onSaveProfile,
  });

  function requestClose() {
    if (busy || guardianBusy) return;
    onClose();
  }

  const dialogRef = useDialogA11y({ onClose: requestClose });

  async function handleLicenseSubmit(event: FormEvent) {
    event.preventDefault();
    const licenseValidationError = licenseError(license);
    if (licenseValidationError) {
      setProfileError(licenseValidationError);
      return;
    }
    await onSaveLicense(license);
  }

  const panelBusy = busy || guardianBusy;
  const isPending = !member.hasLinkedAccount;
  const showInviteActions = isPending && canEditMember;
  const hasValidInvite = isMemberInviteValid(member);
  const inviteExpired =
    Boolean(member.pendingInviteCode) &&
    member.pendingInviteExpiresAt != null &&
    !hasValidInvite;
  const canEmailInvite = Boolean(member.email?.trim()) && hasValidInvite;
  const showAdminSection =
    canEditMember || canEditLicense || canEditRights || isOwnProfile;
  const showDangerSection = canRemoveMember;
  const sparringTeams = onSetSparring
    ? member.playerTeams.filter((team) => canToggleSparring?.(team.teamId))
    : [];

  return (
    <div
      className={dialogStyles.backdrop}
      role="presentation"
      onClick={requestClose}
    >
      <FadeScrollArea
        wrapRef={dialogRef}
        className={`${panelStyles.panel} ${dialogStyles.panel} ${styles.panel}`}
        viewportClassName={`${dialogStyles.body} ${styles.panelContent}`}
        data-tone="blue"
        role="dialog"
        aria-modal="true"
        aria-labelledby="member-detail-title"
        onClick={(mouseEvent) => mouseEvent.stopPropagation()}
      >
        <MemberDetailHeader
          member={member}
          panelBusy={panelBusy}
          isPending={isPending}
          canEditMember={canEditMember}
          editingName={editingName}
          firstName={firstName}
          lastName={lastName}
          profileError={profileError}
          onFirstNameChange={setFirstName}
          onLastNameChange={setLastName}
          onNameSubmit={handleNameSubmit}
          onStartEditingName={startEditingName}
          onCancelEditingName={cancelEditingName}
          onClose={requestClose}
        />

        <MemberDetailStatusSection
          member={member}
          panelBusy={panelBusy}
          isPending={isPending}
          canEditMember={canEditMember}
          canSeeContact={canSeeContact}
          editingEmail={editingEmail}
          email={email}
          profileError={profileError}
          onEmailChange={setEmail}
          onEmailSubmit={handleEmailSubmit}
          onStartEditingEmail={startEditingEmail}
          onCancelEditingEmail={cancelEditingEmail}
        />

        {sparringTeams.length > 0 && onSetSparring ? (
          <section className={styles.section} data-tone="blue">
            <h3 className={styles.sectionTitle}>Sparring</h3>
            <div className={styles.sectionBody}>
              <SettingRows>
                {sparringTeams.map((team) => (
                  <ToggleRow
                    key={team.teamId}
                    label={team.teamName}
                    description="Sparring : s’entraîne avec l’équipe, pas convoqué d’office aux matchs."
                    checked={team.sparring}
                    disabled={panelBusy}
                    onChange={(sparring) => void onSetSparring(team.teamId, sparring)}
                  />
                ))}
              </SettingRows>
            </div>
          </section>
        ) : null}

        {(canManageParents || showInviteActions) ? (
          <MemberDetailAccessSection
            member={member}
            panelBusy={panelBusy}
            canManageParents={canManageParents}
            showInviteActions={showInviteActions}
            guardian={guardian}
            guardianBusy={guardianBusy}
            guardianError={guardianError}
            guardianEmail={guardianEmail}
            inviteExpired={inviteExpired}
            hasValidInvite={hasValidInvite}
            canEmailInvite={canEmailInvite}
            onGuardianEmailChange={setGuardianEmail}
            onInviteParent={handleInviteParent}
            onRevokeParent={() => void handleRevokeParent()}
            onExtendInvite={() => void onExtendInvite()}
            onRegenerateInvite={() => void onRegenerateInvite()}
            onCopyInvite={onCopyInvite}
            onEmailInvite={onEmailInvite}
          />
        ) : null}

        {showAdminSection ? (
          <MemberDetailAdminSection
            member={member}
            panelBusy={panelBusy}
            busy={busy}
            canEditLicense={canEditLicense}
            canEditRights={canEditRights}
            isOwnProfile={isOwnProfile}
            isTeamCoach={isTeamCoach}
            coachedTeamNames={coachedTeamNames}
            coachPermissions={activeClub?.coachPermissions}
            license={license}
            onLicenseChange={setLicense}
            onLicenseSubmit={handleLicenseSubmit}
            onChangePermissions={onChangePermissions}
          />
        ) : null}

        {showDangerSection ? (
          <MemberDetailDangerSection
            member={member}
            panelBusy={panelBusy}
            canRemoveMember={canRemoveMember}
            confirmRemove={confirmRemove}
            onConfirmRemoveChange={setConfirmRemove}
            onRemove={() => void onRemove()}
          />
        ) : null}

        {error ? (
          <p className={dialogStyles.error} role="alert">
            {error}
          </p>
        ) : null}
      </FadeScrollArea>
    </div>
  );
}
