"use client";

import type { FormEvent } from "react";
import { badgeLabel } from "@/lib/copy/badgeCopy";
import type { MemberRow } from "@/lib/members/membersView";
import { MemberAvatar } from "./MemberAvatar";
import { PencilIcon, ThumbUpIcon, CrossIcon } from "./MemberDetailIcons";
import dialogStyles from "./DashboardDialog.module.css";
import styles from "./MemberDetailPanel.module.css";

/** En-tête de la fiche : avatar, nom (éditable inline), bouton fermer. */
export function MemberDetailHeader({
  member,
  panelBusy,
  isPending,
  canEditMember,
  editingName,
  firstName,
  lastName,
  profileError,
  onFirstNameChange,
  onLastNameChange,
  onNameSubmit,
  onStartEditingName,
  onCancelEditingName,
  onClose,
}: {
  member: MemberRow;
  panelBusy: boolean;
  isPending: boolean;
  canEditMember: boolean;
  editingName: boolean;
  firstName: string;
  lastName: string;
  profileError: string | null;
  onFirstNameChange: (value: string) => void;
  onLastNameChange: (value: string) => void;
  onNameSubmit: (event: FormEvent) => void;
  onStartEditingName: () => void;
  onCancelEditingName: () => void;
  onClose: () => void;
}) {
  return (
    <header className={dialogStyles.header}>
      <div className={styles.headerMain}>
        <p className={dialogStyles.eyebrow}>
          {badgeLabel(member.badge)}
        </p>
        {editingName ? (
          <form
            id="member-detail-title"
            className={styles.nameEditForm}
            onSubmit={onNameSubmit}
          >
            <input
              className={styles.input}
              value={firstName}
              onChange={(event) => onFirstNameChange(event.target.value)}
              disabled={panelBusy}
              required
              autoComplete="off"
              autoFocus
              aria-label="Prénom"
              placeholder="Prénom"
            />
            <input
              className={styles.input}
              value={lastName}
              onChange={(event) => onLastNameChange(event.target.value)}
              disabled={panelBusy}
              required
              autoComplete="off"
              aria-label="Nom"
              placeholder="Nom"
            />
            <button
              type="submit"
              className={`${styles.iconAction} ${styles.iconConfirm}`}
              disabled={panelBusy}
              aria-label="Enregistrer le nom"
              title="Enregistrer"
            >
              <ThumbUpIcon />
            </button>
            <button
              type="button"
              className={`${styles.iconAction} ${styles.iconCancel}`}
              disabled={panelBusy}
              onClick={onCancelEditingName}
              aria-label="Annuler"
              title="Annuler"
            >
              <CrossIcon />
            </button>
          </form>
        ) : (
          <div className={styles.titleRow}>
            <MemberAvatar
              displayName={member.displayName}
              avatarUrl={member.avatarUrl}
              hasLinkedAccount={member.hasLinkedAccount}
            />
            <h2 id="member-detail-title" className={dialogStyles.title}>
              {member.displayName}
            </h2>
            {isPending && canEditMember ? (
              <button
                type="button"
                className={styles.pencilButton}
                onClick={onStartEditingName}
                disabled={panelBusy}
                aria-label="Modifier le prénom et le nom"
                title="Modifier le prénom et le nom"
              >
                <PencilIcon />
              </button>
            ) : null}
          </div>
        )}
        {profileError && editingName ? (
          <p className={dialogStyles.error} role="alert">
            {profileError}
          </p>
        ) : null}
      </div>
      <button
        type="button"
        className={dialogStyles.closeButton}
        onClick={onClose}
        disabled={panelBusy}
        aria-label="Fermer la fiche"
      >
        ×
      </button>
    </header>
  );
}
