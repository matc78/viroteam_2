import type { MemberImportReport, MembersImportPlan } from "@/lib/members/membersCsv";
import { FadeScrollArea } from "@/components/dashboard/FadeScrollArea";
import dialogStyles from "./DashboardDialog.module.css";
import styles from "./ImportMembersDialog.module.css";
import { ImportPlanPreview, ImportReportStats } from "./ImportMembersDialogPreview";

/** Bloc rapport affiché après l’exécution de l’import. */
export function ImportMembersReportBlock({
  report,
  plan,
  onClose,
}: {
  report: MemberImportReport;
  plan: MembersImportPlan | null;
  onClose: () => void;
}) {
  return (
    <div className={styles.report}>
      <div className={styles.reportHeader}>
        <p className={styles.reportStatus} data-tone={report.failed > 0 ? "warn" : "ok"}>
          {report.failed > 0
            ? "Import terminé avec des erreurs"
            : "Import terminé"}
        </p>
        <p className={styles.summary}>
          {report.created + report.updated} membre
          {report.created + report.updated > 1 ? "s" : ""} traité
          {report.created + report.updated > 1 ? "s" : ""}
          {report.teamsCreated + report.teamsUpdated > 0
            ? ` · ${report.teamsCreated + report.teamsUpdated} équipe${
                report.teamsCreated + report.teamsUpdated > 1 ? "s" : ""
              }`
            : ""}
          {report.emailsSent > 0
            ? ` · ${report.emailsSent} invitation${report.emailsSent > 1 ? "s" : ""} envoyée${report.emailsSent > 1 ? "s" : ""}`
            : ""}
          .
        </p>
      </div>
      <ImportReportStats report={report} />
      {plan ? <ImportPlanPreview plan={plan} /> : null}
      {report.errors.length > 0 ? (
        <div className={styles.reportErrors} role="alert">
          <p className={styles.previewSectionLabel}>
            À corriger ({report.errors.length})
          </p>
          <FadeScrollArea className={styles.errorScroll}>
            <ul className={styles.reportList}>
              {report.errors.map((item) => (
                <li key={item}>{item}</li>
              ))}
            </ul>
          </FadeScrollArea>
        </div>
      ) : null}
      <div className={dialogStyles.actions}>
        <button
          type="button"
          className={dialogStyles.button}
          onClick={onClose}
        >
          Fermer
        </button>
      </div>
    </div>
  );
}
