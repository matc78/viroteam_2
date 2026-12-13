"use client";

import { ChangeEvent, useMemo, useState } from "react";
import type { TeamOption } from "@/lib/firebase/eventService";
import {
  buildMembersImportPlan,
  downloadTextFile,
  membersCsvTemplate,
  type MemberImportReport,
  type MembersImportPlan,
} from "@/lib/members/membersCsv";
import {
  downloadMembersExcelTemplate,
  excelFileToCsvText,
} from "@/lib/members/membersExcel";
import { teamCategoriesForSport } from "@/lib/teams/teamCategories";
import { FadeScrollArea } from "@/components/dashboard/FadeScrollArea";
import { ViroLogoLoader } from "@/components/common/ViroLogoLoader";
import { useDialogA11y } from "@/lib/ui/useDialogA11y";
import panelStyles from "./DashboardPanel.module.css";
import dialogStyles from "./DashboardDialog.module.css";
import styles from "./ImportMembersDialog.module.css";
import type { FormatTab } from "./ImportMembersDialogHelpers";
import { ImportMembersConfirmSection } from "./ImportMembersDialogConfirmSection";
import {
  CsvImportFileFields,
  ExcelImportFileField,
} from "./ImportMembersDialogFileInputs";
import {
  CsvImportHelpSection,
  ExcelImportHelpSection,
  OtherImportHelpSection,
} from "./ImportMembersDialogHelpSections";
import { ImportMembersReportBlock } from "./ImportMembersDialogReport";

/** Props dialog import membres. */
type ImportMembersDialogProps = {
  sport: string;
  existingMembers: Array<{
    memberId: string;
    firstName: string;
    lastName: string;
    accountUid?: string | null;
  }>;
  teams: TeamOption[];
  busy: boolean;
  error: string | null;
  report: MemberImportReport | null;
  onClose: () => void;
  onImport: (
    plan: MembersImportPlan,
    meta: { sendInvites: boolean },
  ) => Promise<void>;
};

/** Dialog import membres (CSV / Excel / Autres) avec preview et rapport. */
export function ImportMembersDialog({
  sport,
  existingMembers,
  teams,
  busy,
  error,
  report,
  onClose,
  onImport,
}: ImportMembersDialogProps) {
  const [formatTab, setFormatTab] = useState<FormatTab>("csv");
  const [rawCsv, setRawCsv] = useState("");
  const [sendInvites, setSendInvites] = useState(false);
  const [excelReadError, setExcelReadError] = useState<string | null>(null);
  const [excelFileName, setExcelFileName] = useState<string | null>(null);
  const [csvFileName, setCsvFileName] = useState<string | null>(null);

  const plan = useMemo(
    () =>
      rawCsv.trim()
        ? buildMembersImportPlan({
            content: rawCsv,
            sport,
            existingMembers,
            existingTeams: teams,
          })
        : null,
    [rawCsv, sport, existingMembers, teams],
  );

  const canImport = Boolean(
    plan &&
      plan.blockingErrors.length === 0 &&
      plan.memberActions.length > 0,
  );
  const showImportControls = formatTab === "csv" || formatTab === "excel";

  const allowedCategories =
    plan?.allowedCategories ?? teamCategoriesForSport(sport);
  const categoryExample = allowedCategories[0] ?? "U13";

  function requestClose() {
    if (busy) return;
    onClose();
  }

  const dialogRef = useDialogA11y({ onClose: requestClose });

  function handleCsvFileChange(event: ChangeEvent<HTMLInputElement>) {
    const file = event.target.files?.[0];
    if (!file) return;
    setExcelReadError(null);
    setExcelFileName(null);
    setCsvFileName(file.name);
    const reader = new FileReader();
    reader.onload = () => {
      setRawCsv(String(reader.result ?? ""));
    };
    reader.readAsText(file, "UTF-8");
  }

  async function handleExcelFileChange(event: ChangeEvent<HTMLInputElement>) {
    const file = event.target.files?.[0];
    if (!file) return;
    setExcelReadError(null);
    setExcelFileName(file.name);
    setCsvFileName(null);
    try {
      const csvText = await excelFileToCsvText(file);
      setRawCsv(csvText);
    } catch (err: unknown) {
      setRawCsv("");
      setExcelReadError(
        err instanceof Error
          ? err.message
          : "Fichier Excel illisible. Corrigez le fichier puis réessayez.",
      );
    }
  }

  function handleManualCsvChange(value: string) {
    setExcelReadError(null);
    setExcelFileName(null);
    setCsvFileName(null);
    setRawCsv(value);
  }

  function handleDownloadCsvTemplate() {
    downloadTextFile({
      filename: "modele-membres-viroteam.csv",
      content: `\uFEFF${membersCsvTemplate({ categoryExample })}`,
    });
  }

  function handleDownloadExcelTemplate() {
    void downloadMembersExcelTemplate({ categoryExample });
  }

  return (
    <div
      className={dialogStyles.backdrop}
      role="presentation"
      onClick={requestClose}
    >
      <div className={styles.dialogShell}>
        <FadeScrollArea
          wrapRef={dialogRef}
          className={`${panelStyles.panel} ${dialogStyles.panel} ${styles.panel}`}
          viewportClassName={dialogStyles.body}
          data-tone="amber"
          role="dialog"
          aria-modal="true"
          aria-labelledby="import-members-title"
          aria-busy={busy}
          onClick={(mouseEvent) => mouseEvent.stopPropagation()}
        >
        <header className={dialogStyles.header}>
          <div>
            <p className={dialogStyles.eyebrow}>Import</p>
            <h2 id="import-members-title" className={dialogStyles.title}>
              Importer des membres
            </h2>
          </div>
          <button
            type="button"
            className={dialogStyles.closeButton}
            onClick={requestClose}
            disabled={busy}
            aria-label="Fermer"
          >
            ×
          </button>
        </header>

        {report ? (
          <ImportMembersReportBlock
            report={report}
            plan={plan}
            onClose={requestClose}
          />
        ) : (
          <>
            <div className={styles.tabs} role="tablist" aria-label="Format d’import">
              {(
                [
                  { id: "csv", label: "CSV", tone: styles.tabCsv },
                  { id: "excel", label: "Excel", tone: styles.tabExcel },
                  { id: "other", label: "Autres", tone: styles.tabOther },
                ] as const
              ).map((tab) => (
                <button
                  key={tab.id}
                  type="button"
                  role="tab"
                  aria-selected={formatTab === tab.id}
                  className={`${styles.tab} ${tab.tone} ${
                    formatTab === tab.id ? styles.tabActive : ""
                  }`}
                  onClick={() => setFormatTab(tab.id)}
                  disabled={busy}
                >
                  {tab.label}
                </button>
              ))}
            </div>

            {formatTab === "csv" ? (
              <CsvImportHelpSection
                sport={sport}
                allowedCategories={allowedCategories}
                categoryExample={categoryExample}
                onDownloadCsvTemplate={handleDownloadCsvTemplate}
              />
            ) : null}

            {formatTab === "excel" ? (
              <ExcelImportHelpSection
                sport={sport}
                allowedCategories={allowedCategories}
                categoryExample={categoryExample}
                onDownloadExcelTemplate={handleDownloadExcelTemplate}
              />
            ) : null}

            {formatTab === "other" ? (
              <OtherImportHelpSection
                busy={busy}
                onGoToCsvTab={() => setFormatTab("csv")}
              />
            ) : null}

            {formatTab === "csv" ? (
              <CsvImportFileFields
                busy={busy}
                csvFileName={csvFileName}
                rawCsv={rawCsv}
                onCsvFileChange={handleCsvFileChange}
                onManualCsvChange={handleManualCsvChange}
              />
            ) : null}

            {formatTab === "excel" ? (
              <ExcelImportFileField
                busy={busy}
                excelFileName={excelFileName}
                onExcelFileChange={(event) => {
                  void handleExcelFileChange(event);
                }}
              />
            ) : null}

            {excelReadError && formatTab === "excel" ? (
              <div className={styles.blockingError} role="alert">
                <p className={styles.blockingTitle}>
                  Fichier Excel illisible. Corrigez le fichier puis réessayez.
                </p>
                <p className={styles.summary}>{excelReadError}</p>
              </div>
            ) : null}

            {showImportControls ? (
              <ImportMembersConfirmSection
                plan={plan}
                busy={busy}
                canImport={canImport}
                sendInvites={sendInvites}
                error={error}
                onSendInvitesChange={setSendInvites}
                onImport={() => {
                  if (!plan || !canImport) return;
                  void onImport(plan, { sendInvites });
                }}
                onCancel={requestClose}
              />
            ) : (
              <div className={dialogStyles.actions}>
                <button
                  type="button"
                  className={dialogStyles.buttonSecondary}
                  onClick={requestClose}
                  disabled={busy}
                >
                  Fermer
                </button>
              </div>
            )}
          </>
        )}
        </FadeScrollArea>
        {busy ? (
          <div
            className={styles.busyOverlay}
            role="status"
            aria-live="polite"
            aria-busy="true"
            onClick={(mouseEvent) => mouseEvent.stopPropagation()}
          >
            <div className={styles.busyCard}>
              <ViroLogoLoader size={40} label="Import en cours…" />
              <p className={styles.busyTitle}>Import en cours…</p>
              <p className={styles.busyHint}>
                {plan
                  ? `Traitement de ${plan.memberActions.length} membre${
                      plan.memberActions.length > 1 ? "s" : ""
                    } et des équipes. Ne fermez pas cette fenêtre.`
                  : "Traitement du fichier en cours. Ne fermez pas cette fenêtre."}
              </p>
              <div className={styles.busyBarTrack} aria-hidden="true">
                <div className={styles.busyBarFill} />
              </div>
            </div>
          </div>
        ) : null}
      </div>
    </div>
  );
}
