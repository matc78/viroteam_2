"use client";

import type { FormEvent } from "react";
import type { MemberGuardianView } from "@/lib/firebase/guardianService";
import type { MemberRow } from "@/lib/members/membersView";
import { InviteEmailButton } from "./InviteEmailButton";
import dialogStyles from "./DashboardDialog.module.css";
import styles from "./MemberDetailPanel.module.css";

/** Section « Accès » : parent rattaché et code d’invitation du membre. */
export function MemberDetailAccessSection({
  member,
  panelBusy,
  canManageParents,
  showInviteActions,
  guardian,
  guardianBusy,
  guardianError,
  guardianEmail,
  inviteExpired,
  hasValidInvite,
  canEmailInvite,
  onGuardianEmailChange,
  onInviteParent,
  onRevokeParent,
  onExtendInvite,
  onRegenerateInvite,
  onCopyInvite,
  onEmailInvite,
}: {
  member: MemberRow;
  panelBusy: boolean;
  canManageParents: boolean;
  showInviteActions: boolean;
  guardian: MemberGuardianView | null;
  guardianBusy: boolean;
  guardianError: string | null;
  guardianEmail: string;
  inviteExpired: boolean;
  hasValidInvite: boolean;
  canEmailInvite: boolean;
  onGuardianEmailChange: (value: string) => void;
  onInviteParent: (event: FormEvent) => void;
  onRevokeParent: () => void;
  onExtendInvite: () => void;
  onRegenerateInvite: () => void;
  onCopyInvite: () => void;
  onEmailInvite: () => Promise<boolean>;
}) {
  return (
    <section className={styles.section} data-tone="amber">
      <h3 className={styles.sectionTitle}>Accès</h3>
      <div className={styles.sectionBody}>
        <div
          className={`${styles.accessGrid}${
            showInviteActions && canManageParents
              ? ""
              : ` ${styles.accessGridSingle}`
          }`}
        >
          {canManageParents ? (
            <div className={styles.accessColumn}>
              <p className={styles.blockLabel}>Parent</p>
              <div className={styles.accessLead}>
                {guardian?.status ? (
                  <>
                    <p className={styles.inviteCode}>
                      {guardian.displayName ||
                        guardian.email ||
                        "Parent invité"}
                      {guardian.inviteExpired
                        ? " · invitation expirée"
                        : guardian.status === "pending"
                          ? " · en attente"
                          : ""}
                    </p>
                    {guardian.invitationCode ? (
                      <p className={styles.inviteMeta}>
                        Code : {guardian.invitationCode}
                        {guardian.expiresAt
                          ? ` · ${guardian.inviteExpired ? "expiré" : "expire"} le ${guardian.expiresAt.toLocaleDateString("fr-FR")}`
                          : ""}
                      </p>
                    ) : null}
                  </>
                ) : guardianError ? (
                  <p className={styles.centeredNote} role="alert">
                    {guardianError}
                  </p>
                ) : (
                  <p className={styles.centeredNote}>
                    Un parent par enfant — planning, RSVP et cotisation.
                  </p>
                )}
              </div>
              <div className={styles.accessActions}>
                {guardian?.status ? (
                  <button
                    type="button"
                    className={dialogStyles.buttonSecondary}
                    disabled={panelBusy}
                    onClick={onRevokeParent}
                  >
                    {guardianBusy ? "Révocation…" : "Révoquer"}
                  </button>
                ) : (
                  <form
                    className={styles.row}
                    onSubmit={onInviteParent}
                  >
                    <input
                      className={styles.input}
                      type="email"
                      value={guardianEmail}
                      onChange={(event) =>
                        onGuardianEmailChange(event.target.value)
                      }
                      placeholder="email du parent"
                      disabled={panelBusy}
                      aria-label="E-mail du parent"
                    />
                    <button
                      type="submit"
                      className={`${dialogStyles.buttonSecondary} ${styles.rowAction}`}
                      disabled={panelBusy}
                    >
                      {guardianBusy ? "Invitation…" : "Inviter"}
                    </button>
                  </form>
                )}
              </div>
              <div className={styles.accessFooter}>
                {guardianError && guardian?.status ? (
                  <p className={styles.centeredNote} role="alert">
                    {guardianError}
                  </p>
                ) : null}
              </div>
            </div>
          ) : null}

          {showInviteActions ? (
            <div className={styles.accessColumn}>
              <p className={styles.blockLabel}>Code invitation</p>
              <div className={styles.accessLead}>
                {member.pendingInviteCode ? (
                  <>
                    <p className={styles.inviteCode}>
                      {member.pendingInviteCode}
                    </p>
                    {member.pendingInviteExpiresAt ? (
                      <p className={styles.inviteMeta}>
                        {inviteExpired ? "Expiré le" : "Expire le"}{" "}
                        {member.pendingInviteExpiresAt.toLocaleDateString(
                          "fr-FR",
                        )}
                      </p>
                    ) : null}
                  </>
                ) : (
                  <p className={styles.centeredNote}>
                    Aucune invitation active
                  </p>
                )}
              </div>
              <div className={styles.accessActions}>
                {member.pendingInviteCode ? (
                  <div className={styles.inviteActions}>
                    <button
                      type="button"
                      className={`${dialogStyles.buttonSecondary} ${styles.inviteAction}`}
                      disabled={panelBusy}
                      onClick={onExtendInvite}
                    >
                      Prolonger
                    </button>
                    <button
                      type="button"
                      className={`${dialogStyles.buttonSecondary} ${styles.inviteAction}`}
                      disabled={panelBusy}
                      onClick={onRegenerateInvite}
                    >
                      Nouveau code
                    </button>
                  </div>
                ) : (
                  <button
                    type="button"
                    className={dialogStyles.buttonSecondary}
                    disabled={panelBusy}
                    onClick={onRegenerateInvite}
                  >
                    Créer un code
                  </button>
                )}
              </div>
              <div className={styles.accessFooter}>
                <div className={styles.primaryActions}>
                  {hasValidInvite ? (
                    <>
                      {canEmailInvite ? (
                        <InviteEmailButton
                          onSend={onEmailInvite}
                          disabled={panelBusy}
                        />
                      ) : null}
                      <button
                        type="button"
                        className={
                          canEmailInvite
                            ? dialogStyles.buttonSecondary
                            : dialogStyles.button
                        }
                        onClick={onCopyInvite}
                        disabled={panelBusy}
                      >
                        Copier l’invitation
                      </button>
                    </>
                  ) : (
                    <button
                      type="button"
                      className={dialogStyles.button}
                      disabled={panelBusy}
                      onClick={onRegenerateInvite}
                    >
                      Générer nouveau code
                    </button>
                  )}
                </div>
              </div>
            </div>
          ) : null}
        </div>
      </div>
    </section>
  );
}
