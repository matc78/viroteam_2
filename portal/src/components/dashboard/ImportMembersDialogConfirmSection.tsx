import type { MembersImportPlan } from "@/lib/members/membersCsv";
import { FadeScrollArea } from "@/components/dashboard/FadeScrollArea";
import dialogStyles from "./DashboardDialog.module.css";
import styles from "./ImportMembersDialog.module.css";
import { ImportPlanPreview, ImportPlanStats } from "./ImportMembersDialogPreview";
import { importRoleLabel } from "./ImportMembersDialogHelpers";

/** Contrôles de confirmation de l’import : envoi des mails, erreurs bloquantes, aperçu et actions. */
export function ImportMembersConfirmSection({
  plan,
  busy,
  canImport,
  sendInvites,
  error,
  onSendInvitesChange,
  onImport,
  onCancel,
}: {
  plan: MembersImportPlan | null;
  busy: boolean;
  canImport: boolean;
  sendInvites: boolean;
  error: string | null;
  onSendInvitesChange: (checked: boolean) => void;
  onImport: () => void;
  onCancel: () => void;
}) {
  return (
    <>
      <label className={styles.checkRow}>
        <input
          type="checkbox"
          className={styles.checkInput}
          checked={sendInvites}
          onChange={(event) => onSendInvitesChange(event.target.checked)}
          disabled={busy}
        />
        <span className={styles.checkBox} aria-hidden="true" />
        <span className={styles.checkLabel}>
          Envoyer maintenant les mails aux lignes qui ont un e-mail
          (sinon plus tard dans l’onglet Activation)
        </span>
      </label>

      {plan && plan.blockingErrors.length > 0 ? (
        <div className={styles.blockingError} role="alert">
          <p className={styles.blockingTitle}>
            Import impossible : {plan.blockingErrors.length} erreur
            {plan.blockingErrors.length > 1 ? "s" : ""} détectée
            {plan.blockingErrors.length > 1 ? "s" : ""}. Corrigez le
            fichier puis réessayez.
          </p>
          <FadeScrollArea className={styles.errorScroll}>
            <ul className={styles.reportList}>
              {plan.blockingErrors.map((item) => (
                <li key={item}>{item}</li>
              ))}
            </ul>
          </FadeScrollArea>
        </div>
      ) : null}

      {canImport && plan ? (
        <>
          <div className={styles.previewBox}>
            <p className={styles.previewLead}>
              {plan.memberActions.length} membre
              {plan.memberActions.length > 1 ? "s" : ""} prêt
              {plan.memberActions.length > 1 ? "s" : ""} à importer
              {plan.stats.admins > 0
                ? ` · ${plan.stats.admins} admin${plan.stats.admins > 1 ? "s" : ""}`
                : ""}
              {plan.stats.withTeam > 0
                ? ` · ${plan.stats.withTeam} rattachement${plan.stats.withTeam > 1 ? "s" : ""} équipe`
                : ""}
              {plan.stats.withoutEmail > 0
                ? ` · ${plan.stats.withoutEmail} sans e-mail (invite plus tard)`
                : ""}
              .
            </p>
            <ImportPlanStats plan={plan} />
            <ImportPlanPreview plan={plan} />
          </div>
          <details className={styles.detailToggle}>
            <summary className={styles.detailSummary}>
              Voir le détail des lignes (
              {Math.min(plan.memberActions.length, 50)}
              {plan.memberActions.length > 50 ? "+" : ""})
            </summary>
            <FadeScrollArea className={styles.tableWrap} axis="both">
              <table className={styles.table}>
                <thead>
                  <tr>
                    <th>Ligne</th>
                    <th>Nom</th>
                    <th>Droits / équipe</th>
                    <th>Équipe</th>
                    <th>Catégorie</th>
                    <th>Action</th>
                  </tr>
                </thead>
                <tbody>
                  {plan.memberActions.slice(0, 50).map((action) => {
                    const tone =
                      action.action === "update"
                        ? styles.rowWarn
                        : styles.rowOk;
                    return (
                      <tr key={action.lineNumber} className={tone}>
                        <td>{action.lineNumber}</td>
                        <td>
                          {action.firstName} {action.lastName}
                        </td>
                        <td>{importRoleLabel(action.role)}</td>
                        <td>
                          {action.teamIgnoredForAdmin
                            ? "— (admin, manuel)"
                            : action.teamName || "—"}
                        </td>
                        <td>{action.category || "—"}</td>
                        <td>
                          {action.action === "create"
                            ? "Créer"
                            : "Mettre à jour"}
                          {action.role === "admin" &&
                          action.email
                            ? " · invitation"
                            : ""}
                        </td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </FadeScrollArea>
          </details>
        </>
      ) : null}

      {error ? (
        <p className={dialogStyles.error} role="alert">
          {error}
        </p>
      ) : null}

      <div className={dialogStyles.actions}>
        <button
          type="button"
          className={dialogStyles.buttonSecondary}
          onClick={onCancel}
          disabled={busy}
        >
          Annuler
        </button>
        <button
          type="button"
          className={dialogStyles.button}
          disabled={busy || !canImport || !plan}
          onClick={onImport}
        >
          {busy
            ? "Import en cours…"
            : canImport && plan
              ? `Confirmer l’import (${plan.memberActions.length})`
              : "Confirmer l’import"}
        </button>
      </div>
    </>
  );
}
