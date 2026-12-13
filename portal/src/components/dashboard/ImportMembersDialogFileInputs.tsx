import type { ChangeEvent } from "react";
import dialogStyles from "./DashboardDialog.module.css";
import styles from "./ImportMembersDialog.module.css";

/** Champ fichier CSV + zone de collage du CSV. */
export function CsvImportFileFields({
  busy,
  csvFileName,
  rawCsv,
  onCsvFileChange,
  onManualCsvChange,
}: {
  busy: boolean;
  csvFileName: string | null;
  rawCsv: string;
  onCsvFileChange: (event: ChangeEvent<HTMLInputElement>) => void;
  onManualCsvChange: (value: string) => void;
}) {
  return (
    <>
      <div className={dialogStyles.field}>
        <span className={dialogStyles.label}>Fichier CSV</span>
        <label
          className={`${styles.filePicker} ${styles.filePickerCsv} ${
            csvFileName ? styles.filePickerHasFile : ""
          } ${busy ? styles.filePickerDisabled : ""}`}
        >
          <input
            className={styles.fileInputHidden}
            type="file"
            accept=".csv,text/csv"
            onChange={onCsvFileChange}
            disabled={busy}
          />
          <span className={styles.filePickerButton}>
            Choisir un fichier
          </span>
          <span className={styles.filePickerName}>
            {csvFileName ?? "Aucun fichier choisi"}
          </span>
        </label>
      </div>
      <label className={dialogStyles.field}>
        <span className={dialogStyles.label}>Ou coller le CSV</span>
        <textarea
          className={styles.textarea}
          value={rawCsv}
          onChange={(event) => onManualCsvChange(event.target.value)}
          placeholder="firstName,lastName,role,email,license,team,category"
          disabled={busy}
        />
      </label>
    </>
  );
}

/** Champ fichier Excel (.xlsx). */
export function ExcelImportFileField({
  busy,
  excelFileName,
  onExcelFileChange,
}: {
  busy: boolean;
  excelFileName: string | null;
  onExcelFileChange: (event: ChangeEvent<HTMLInputElement>) => void;
}) {
  return (
    <div className={dialogStyles.field}>
      <span className={dialogStyles.label}>Fichier Excel (.xlsx)</span>
      <label
        className={`${styles.filePicker} ${styles.filePickerExcel} ${
          excelFileName ? styles.filePickerHasFile : ""
        } ${busy ? styles.filePickerDisabled : ""}`}
      >
        <input
          className={styles.fileInputHidden}
          type="file"
          accept=".xlsx,.xls,application/vnd.openxmlformats-officedocument.spreadsheetml.sheet,application/vnd.ms-excel"
          onChange={onExcelFileChange}
          disabled={busy}
        />
        <span className={styles.filePickerButton}>
          Choisir un fichier
        </span>
        <span className={styles.filePickerName}>
          {excelFileName ?? "Aucun fichier choisi"}
        </span>
      </label>
    </div>
  );
}
