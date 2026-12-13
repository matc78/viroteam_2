"use client";

import {
  FEE_PAYMENT_METHOD_OPTIONS,
  FeePaymentMethod,
} from "@/lib/dashboard/feesConfig";
import panelStyles from "./DashboardPanel.module.css";
import styles from "./FeesConfigForm.module.css";

type FeesOfflineSectionProps = {
  paymentInstructions: string;
  onPaymentInstructionsChange: (value: string) => void;
  iban: string;
  onIbanChange: (value: string) => void;
  paymentMethods: FeePaymentMethod[];
  /** Le toggle CB ajoute/retire `carte_bancaire` de la liste affichée. */
  onlinePaymentEnabled: boolean;
  onToggleMethod: (method: FeePaymentMethod) => void;
};

/** Section « Paiement hors ligne » : consignes, IBAN et moyens acceptés. */
export function FeesOfflineSection({
  paymentInstructions,
  onPaymentInstructionsChange,
  iban,
  onIbanChange,
  paymentMethods,
  onlinePaymentEnabled,
  onToggleMethod,
}: FeesOfflineSectionProps) {
  return (
    <section
      className={`${panelStyles.panel} ${styles.section}`}
      data-tone="green"
      aria-labelledby="fees-offline"
    >
      <h2 id="fees-offline" className={styles.sectionTitle}>
        Paiement hors ligne
      </h2>
      <p className={styles.sectionLead}>
        Consignes, IBAN et moyens acceptés hors HelloAsso.
      </p>
      <label className={styles.field}>
        <span className={styles.label}>Consignes de paiement</span>
        <textarea
          className={styles.textarea}
          rows={4}
          value={paymentInstructions}
          onChange={(e) => onPaymentInstructionsChange(e.target.value)}
        />
      </label>
      <label className={styles.field}>
        <span className={styles.label}>IBAN (optionnel)</span>
        <input
          className={styles.input}
          value={iban}
          onChange={(e) => onIbanChange(e.target.value)}
          autoComplete="off"
        />
      </label>
      <fieldset className={styles.fieldset}>
        <legend className={styles.label}>Moyens de paiement</legend>
        <div className={styles.chips}>
          {FEE_PAYMENT_METHOD_OPTIONS.filter(
            (option) =>
              option.id !== "carte_bancaire" || onlinePaymentEnabled,
          ).map((option) => {
            const selected = paymentMethods.includes(option.id);
            return (
              <button
                key={option.id}
                type="button"
                className={
                  selected ? styles.chipSelected : styles.chip
                }
                aria-pressed={selected}
                onClick={() => onToggleMethod(option.id)}
              >
                {option.label}
              </button>
            );
          })}
        </div>
      </fieldset>
    </section>
  );
}
