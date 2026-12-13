"use client";

import { FadeScrollArea } from "@/components/dashboard/FadeScrollArea";
import { useDialogA11y } from "@/lib/ui/useDialogA11y";
import { PlanningSelect } from "./PlanningSelect";
import panelStyles from "./DashboardPanel.module.css";
import dialogStyles from "./DashboardDialog.module.css";
import styles from "./FeesConfigForm.module.css";

type FeesCategoryLinkDialogProps = {
  /** Palier en cours de liaison (non null : dialoge ouvert). */
  tierLabel: string;
  sportCategories: string[];
  categoryDraft: string;
  onCategoryDraftChange: (value: string) => void;
  onClose: () => void;
  onConfirm: () => void;
};

/** Dialoge « Lier à une catégorie sport » d'un palier de cotisation. */
export function FeesCategoryLinkDialog({
  tierLabel,
  sportCategories,
  categoryDraft,
  onCategoryDraftChange,
  onClose,
  onConfirm,
}: FeesCategoryLinkDialogProps) {
  const categoryDialogRef = useDialogA11y({
    onClose,
    enabled: true,
  });

  return (
    <div
      className={dialogStyles.backdrop}
      role="presentation"
      onClick={onClose}
    >
      <FadeScrollArea
        wrapRef={categoryDialogRef}
        className={`${panelStyles.panel} ${dialogStyles.panel} ${styles.categoryDialog}`}
        viewportClassName={dialogStyles.body}
        data-tone="amber"
        role="dialog"
        aria-modal="true"
        aria-labelledby="fees-tier-category-title"
        onClick={(mouseEvent) => mouseEvent.stopPropagation()}
      >
        <header className={dialogStyles.header}>
          <div>
            <p className={dialogStyles.eyebrow}>Tarifs</p>
            <h2
              id="fees-tier-category-title"
              className={dialogStyles.title}
            >
              Lier « {tierLabel} » à une catégorie ?
            </h2>
          </div>
          <button
            type="button"
            className={dialogStyles.closeButton}
            onClick={onClose}
            aria-label="Fermer"
          >
            ×
          </button>
        </header>
        <p className={dialogStyles.hint}>
          Optionnel — utile pour l’application intelligente des
          cotisations selon la catégorie sport des membres.
        </p>
        <label className={styles.field}>
          <span className={styles.label}>Catégorie sport</span>
          <PlanningSelect
            id="fees-tier-category-dialog"
            value={categoryDraft}
            placeholder="Aucune"
            aria-label="Choisir une catégorie sport"
            options={[
              { value: "", label: "Aucune" },
              ...sportCategories.map((category) => ({
                value: category,
                label: category,
              })),
              ...(categoryDraft &&
              !sportCategories.includes(categoryDraft)
                ? [{ value: categoryDraft, label: categoryDraft }]
                : []),
            ]}
            onChange={onCategoryDraftChange}
          />
        </label>
        <div className={styles.categoryDialogActions}>
          <button
            type="button"
            className={styles.ghostButton}
            onClick={onClose}
          >
            Annuler
          </button>
          <button
            type="button"
            className={styles.primaryButton}
            onClick={onConfirm}
          >
            {categoryDraft ? "Lier" : "Ne pas lier"}
          </button>
        </div>
      </FadeScrollArea>
    </div>
  );
}
