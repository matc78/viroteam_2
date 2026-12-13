"use client";

import type { FeeCurrency } from "@/lib/dashboard/feesConfig";
import { FEE_CURRENCY_OPTIONS } from "@/lib/dashboard/feesConfig";
import { maxSeasonEndDate } from "@/lib/planning/seasonEnd";
import { PlanningSelect } from "./PlanningSelect";
import { toDateInputValue } from "./feesConfigFormHelpers";
import panelStyles from "./DashboardPanel.module.css";
import styles from "./FeesConfigForm.module.css";

type FeesSeasonSectionProps = {
  seasonLabel: string;
  onSeasonLabelChange: (value: string) => void;
  seasonLabelOptions: string[];
  currency: FeeCurrency;
  onCurrencyChange: (value: FeeCurrency) => void;
  seasonEndDate: string;
  onSeasonEndDateChange: (value: string) => void;
  paymentDeadline: string;
  onPaymentDeadlineChange: (value: string) => void;
};

/** Section « Saison » : libellé, devise, fin de saison, échéance. */
export function FeesSeasonSection({
  seasonLabel,
  onSeasonLabelChange,
  seasonLabelOptions,
  currency,
  onCurrencyChange,
  seasonEndDate,
  onSeasonEndDateChange,
  paymentDeadline,
  onPaymentDeadlineChange,
}: FeesSeasonSectionProps) {
  return (
    <section
      className={`${panelStyles.panel} ${styles.section}`}
      data-tone="blue"
      aria-labelledby="fees-season"
    >
      <h2 id="fees-season" className={styles.sectionTitle}>
        Saison
      </h2>
      <p className={styles.sectionLead}>
        Libellé, fin de saison sportive, échéance de paiement et devise.
      </p>
      <div className={styles.grid2}>
        <label className={styles.field}>
          <span className={styles.label}>Libellé saison</span>
          <PlanningSelect
            id="fees-season-label"
            value={seasonLabel}
            required
            options={seasonLabelOptions.map((label) => ({
              value: label,
              label,
            }))}
            onChange={onSeasonLabelChange}
          />
        </label>
        <label className={styles.field}>
          <span className={styles.label}>Devise</span>
          <PlanningSelect
            id="fees-currency"
            value={currency}
            options={FEE_CURRENCY_OPTIONS.map((option) => ({
              value: option.id,
              label: option.label,
            }))}
            onChange={(next) => onCurrencyChange(next as FeeCurrency)}
          />
        </label>
        <label className={styles.field}>
          <span className={styles.label}>Fin de saison (planning)</span>
          <input
            className={styles.input}
            type="date"
            value={seasonEndDate}
            max={toDateInputValue(maxSeasonEndDate())}
            onChange={(e) => onSeasonEndDateChange(e.target.value)}
            required
          />
        </label>
        <label className={styles.field}>
          <span className={styles.label}>Date limite de paiement</span>
          <input
            className={styles.input}
            type="date"
            value={paymentDeadline}
            onChange={(e) => onPaymentDeadlineChange(e.target.value)}
          />
        </label>
      </div>
    </section>
  );
}
