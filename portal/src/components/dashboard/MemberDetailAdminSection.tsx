"use client";

import type { FormEvent } from "react";
import {
  isAdminMember,
  type ClubPermission,
} from "@/lib/auth/permissions";
import { permissionsCopy } from "@/lib/copy/permissionsCopy";
import type { MemberRow } from "@/lib/members/membersView";
import { MemberPermissionsEditor } from "./MemberPermissionsEditor";
import type { CoachPermissions } from "@/lib/auth/coachPermissions";
import dialogStyles from "./DashboardDialog.module.css";
import styles from "./MemberDetailPanel.module.css";

/** Section « Admin » : licence et droits (lecture seule sur sa propre fiche). */
export function MemberDetailAdminSection({
  member,
  panelBusy,
  busy,
  canEditLicense,
  canEditRights,
  isOwnProfile,
  isTeamCoach,
  coachedTeamNames,
  coachPermissions,
  license,
  onLicenseChange,
  onLicenseSubmit,
  onChangePermissions,
}: {
  member: MemberRow;
  panelBusy: boolean;
  busy: boolean;
  canEditLicense: boolean;
  canEditRights: boolean;
  isOwnProfile: boolean;
  isTeamCoach: boolean;
  coachedTeamNames: string[];
  coachPermissions?: CoachPermissions;
  license: string;
  onLicenseChange: (value: string) => void;
  onLicenseSubmit: (event: FormEvent) => void;
  onChangePermissions: (permissions: ClubPermission[]) => Promise<void>;
}) {
  return (
    <section className={styles.section} data-tone="green">
      <h3 className={styles.sectionTitle}>Admin</h3>
      <div className={styles.sectionBody}>
        <div className={styles.gridTwo}>
          {canEditLicense ? (
            <form className={styles.block} onSubmit={onLicenseSubmit}>
              <label
                className={styles.blockLabel}
                htmlFor="member-license"
              >
                Numéro de licence
              </label>
              <div className={styles.row}>
                <input
                  id="member-license"
                  className={styles.input}
                  value={license}
                  onChange={(event) => onLicenseChange(event.target.value)}
                  placeholder="Ex. LIC-12345"
                  disabled={panelBusy}
                />
                <button
                  type="submit"
                  className={`${dialogStyles.buttonSecondary} ${styles.rowActionCompact}`}
                  disabled={busy || license.trim() === member.license}
                >
                  OK
                </button>
              </div>
            </form>
          ) : (
            <div className={styles.block}>
              <p className={styles.blockLabel}>Numéro de licence</p>
              <p className={styles.centeredNote}>
                {member.license || "—"}
              </p>
            </div>
          )}

          {canEditRights ? (
            <div className={styles.block}>
              <p className={styles.blockLabel}>
                {permissionsCopy.sectionTitle}
              </p>
              <MemberPermissionsEditor
                permissions={member.permissions}
                isTeamCoach={isTeamCoach}
                coachedTeamNames={coachedTeamNames}
                coachPermissions={coachPermissions}
                busy={panelBusy}
                onSave={onChangePermissions}
              />
            </div>
          ) : (
            <div className={styles.block}>
              <p className={styles.blockLabel}>
                {permissionsCopy.sectionTitle}
              </p>
              <p className={styles.centeredNote}>
                {permissionsCopy.rightsSummary({
                  isAdmin: isAdminMember(member),
                  permissionCount: member.permissions.length,
                  isTeamCoach,
                })}
              </p>
              {isOwnProfile ? (
                <p className={styles.centeredNote}>
                  {permissionsCopy.ownRightsReadonly}
                </p>
              ) : null}
            </div>
          )}
        </div>
      </div>
    </section>
  );
}
