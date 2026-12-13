"use client";

import type { FormEvent } from "react";
import { registrationCopy } from "@/lib/copy/registrationCopy";
import type { MemberRow } from "@/lib/members/membersView";
import { PencilIcon, ThumbUpIcon, CrossIcon } from "./MemberDetailIcons";
import dialogStyles from "./DashboardDialog.module.css";
import styles from "./MemberDetailPanel.module.css";

/** Section « Statut » : inscription, e-mail (éditable), équipes, cotisation. */
export function MemberDetailStatusSection({
  member,
  panelBusy,
  isPending,
  canEditMember,
  canSeeContact,
  editingEmail,
  email,
  profileError,
  onEmailChange,
  onEmailSubmit,
  onStartEditingEmail,
  onCancelEditingEmail,
}: {
  member: MemberRow;
  panelBusy: boolean;
  isPending: boolean;
  canEditMember: boolean;
  canSeeContact: boolean;
  editingEmail: boolean;
  email: string;
  profileError: string | null;
  onEmailChange: (value: string) => void;
  onEmailSubmit: (event: FormEvent) => void;
  onStartEditingEmail: () => void;
  onCancelEditingEmail: () => void;
}) {
  const teamsLabel =
    member.teamLabels.length > 0
      ? member.teamLabels.join(", ")
      : "Aucune";
  const emailDisplay = canSeeContact
    ? member.email?.trim() || "—"
    : "—";

  return (
    <section className={styles.section} data-tone="blue">
      <h3 className={styles.sectionTitle}>Statut</h3>
      <div className={styles.sectionBody}>
        <div className={styles.metaChips}>
          <div className={styles.metaChip}>
            <span className={styles.metaChipLabel}>Inscription</span>
            <span className={styles.metaChipValue}>
              {member.hasLinkedAccount
                ? registrationCopy.linked
                : registrationCopy.notLinked}
            </span>
          </div>
          <div className={`${styles.metaChip} ${styles.metaChipEmail}`}>
            <span className={styles.metaChipLabel}>Email</span>
            {editingEmail ? (
              <form
                className={styles.emailEditForm}
                onSubmit={onEmailSubmit}
              >
                <input
                  className={styles.emailEditInput}
                  type="email"
                  value={email}
                  onChange={(event) => onEmailChange(event.target.value)}
                  disabled={panelBusy}
                  autoFocus
                  placeholder="e-mail (optionnel)"
                  aria-label="E-mail"
                  autoComplete="off"
                />
                <button
                  type="submit"
                  className={`${styles.iconAction} ${styles.iconConfirm}`}
                  disabled={panelBusy}
                  aria-label="Enregistrer l’e-mail"
                  title="Enregistrer"
                >
                  <ThumbUpIcon />
                </button>
                <button
                  type="button"
                  className={`${styles.iconAction} ${styles.iconCancel}`}
                  disabled={panelBusy}
                  onClick={onCancelEditingEmail}
                  aria-label="Annuler"
                  title="Annuler"
                >
                  <CrossIcon />
                </button>
              </form>
            ) : (
              <div className={styles.metaChipValueRow}>
                <span
                  className={styles.metaChipValue}
                  title={member.email?.trim() || undefined}
                >
                  {emailDisplay}
                </span>
                {isPending && canEditMember && canSeeContact ? (
                  <button
                    type="button"
                    className={styles.pencilButton}
                    onClick={onStartEditingEmail}
                    disabled={panelBusy}
                    aria-label="Modifier l’e-mail"
                    title="Modifier l’e-mail"
                  >
                    <PencilIcon />
                  </button>
                ) : null}
              </div>
            )}
            {profileError && editingEmail ? (
              <p className={dialogStyles.error} role="alert">
                {profileError}
              </p>
            ) : null}
          </div>
          <div className={styles.metaChip}>
            <span className={styles.metaChipLabel}>Équipes</span>
            <span className={styles.metaChipValue}>{teamsLabel}</span>
          </div>
          <div className={styles.metaChip}>
            <span className={styles.metaChipLabel}>Cotisation</span>
            <span className={styles.metaChipValue}>{member.feeStatusLabel}</span>
          </div>
        </div>
      </div>
    </section>
  );
}
