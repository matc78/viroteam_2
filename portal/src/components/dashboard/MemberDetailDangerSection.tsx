"use client";

import type { MemberRow } from "@/lib/members/membersView";
import dialogStyles from "./DashboardDialog.module.css";
import styles from "./MemberDetailPanel.module.css";

/** Section « Zone sensible » : suppression du membre / de l'invitation. */
export function MemberDetailDangerSection({
  member,
  panelBusy,
  canRemoveMember,
  confirmRemove,
  onConfirmRemoveChange,
  onRemove,
}: {
  member: MemberRow;
  panelBusy: boolean;
  canRemoveMember: boolean;
  confirmRemove: boolean;
  onConfirmRemoveChange: (confirm: boolean) => void;
  onRemove: () => void;
}) {
  return (
    <section className={styles.section} data-tone="danger">
      <h3 className={styles.sectionTitle}>Zone sensible</h3>
      <div className={styles.sectionBody}>
        {canRemoveMember ? (
          confirmRemove ? (
            <div className={styles.dangerRow}>
              <p className={styles.centeredNote}>
                Confirmer la suppression de {member.displayName} ?
                {member.hasLinkedAccount
                  ? " Cette personne perdra l’accès au chat et à l’historique."
                  : " L’invitation en attente sera annulée."}
              </p>
              <button
                type="button"
                className={dialogStyles.buttonDanger}
                disabled={panelBusy}
                onClick={onRemove}
              >
                Confirmer
              </button>
              <button
                type="button"
                className={dialogStyles.buttonSecondary}
                disabled={panelBusy}
                onClick={() => onConfirmRemoveChange(false)}
              >
                Annuler
              </button>
            </div>
          ) : (
            <button
              type="button"
              className={dialogStyles.buttonDanger}
              disabled={panelBusy}
              onClick={() => onConfirmRemoveChange(true)}
            >
              {member.hasLinkedAccount
                ? "Supprimer le membre"
                : "Supprimer l’invitation"}
            </button>
          )
        ) : (
          <p className={styles.centeredNote}>
            Un administrateur déjà inscrit ne peut pas être supprimé depuis
            cette fiche.
          </p>
        )}
      </div>
    </section>
  );
}
