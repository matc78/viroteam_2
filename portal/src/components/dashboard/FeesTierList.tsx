"use client";

import { useEffect, useRef, useState } from "react";
import type { FeeTierDraft } from "@/lib/dashboard/feesConfig";
import {
  cardFeeCentsFromNet,
  cardGrossCentsFromNet,
} from "@/lib/stripe/cardGrossFromNet";
import { StatusBadge } from "@/components/ui/StatusBadge";
import { CARD_FEE_INFO } from "./feesConfigFormHelpers";
import { formatEuros } from "./feesFormat";
import panelStyles from "./DashboardPanel.module.css";
import styles from "./FeesConfigForm.module.css";

type FeesTierListProps = {
  tiers: FeeTierDraft[];
  onUpdateTier: (
    id: string,
    patch: Partial<Pick<FeeTierDraft, "label" | "amountCents" | "category">>,
  ) => void;
  onAddTier: () => void;
  onRemoveTier: (id: string) => void;
  onOpenCategoryLink: (tier: FeeTierDraft) => void;
};

/** Ligne d'un palier : libellé, catégorie liée, montant, frais CB, suppression. */
function TierRow({
  tier,
  index,
  feeInfoOpenTierId,
  onToggleFeeInfo,
  onUpdateTier,
  onRemoveTier,
  onOpenCategoryLink,
}: {
  tier: FeeTierDraft;
  index: number;
  feeInfoOpenTierId: string | null;
  onToggleFeeInfo: (tierId: string) => void;
  onUpdateTier: FeesTierListProps["onUpdateTier"];
  onRemoveTier: (id: string) => void;
  onOpenCategoryLink: (tier: FeeTierDraft) => void;
}) {
  return (
    <li className={styles.tierRow}>
      <StatusBadge className={styles.tierBadge}>
        #{index + 1}
      </StatusBadge>
      <div className={styles.libelleField}>
        <div className={styles.fieldHeader}>
          <span className={styles.label}>Libellé</span>
          <div className={styles.categoryLinkArea}>
            <button
              type="button"
              className={styles.linkIconButton}
              data-active={tier.category ? "true" : undefined}
              onClick={() => onOpenCategoryLink(tier)}
              title={
                tier.category
                  ? `Catégorie liée : ${tier.category}`
                  : "Lier à une catégorie sport (optionnel)"
              }
              aria-label={
                tier.category
                  ? `Modifier la catégorie liée à ${tier.label}`
                  : `Lier ${tier.label} à une catégorie sport`
              }
            >
              <svg
                className={styles.linkIcon}
                viewBox="0 0 256 256"
                aria-hidden="true"
              >
                <path
                  fill="currentColor"
                  d="M208.49 47.51a72 72 0 0 0-101.82 0L86.34 67.84a8 8 0 0 0 11.32 11.32l20.33-20.33a56 56 0 0 1 79.18 79.18l-20.33 20.33a8 8 0 1 0 11.32 11.32l20.33-20.33a72 72 0 0 0 0-101.82Zm-49.65 128.33-20.33 20.33a56 56 0 0 1-79.18-79.18l20.33-20.33a8 8 0 1 0-11.32-11.32L47.51 106.67a72 72 0 1 0 101.82 101.82l20.33-20.33a8 8 0 0 0-11.32-11.32Zm8.49-76.37-56 56a8 8 0 0 1-11.32-11.32l56-56a8 8 0 0 1 11.32 11.32Z"
                />
              </svg>
            </button>
            {tier.category ? (
              <span className={styles.categoryChip}>
                <button
                  type="button"
                  className={styles.categoryChipLabel}
                  onClick={() => onOpenCategoryLink(tier)}
                  title="Modifier la catégorie liée"
                >
                  {tier.category}
                </button>
                <button
                  type="button"
                  className={styles.categoryChipRemove}
                  onClick={() =>
                    onUpdateTier(tier.id, { category: "" })
                  }
                  aria-label={`Retirer la catégorie ${tier.category}`}
                >
                  ×
                </button>
              </span>
            ) : null}
          </div>
        </div>
        <input
          className={styles.input}
          value={tier.label}
          onChange={(e) =>
            onUpdateTier(tier.id, { label: e.target.value })
          }
          aria-label="Libellé"
        />
      </div>
      <div className={styles.amountRow}>
        <label className={styles.field}>
          <span className={styles.label}>Montant (€)</span>
          <input
            className={styles.input}
            type="number"
            min={0}
            step={0.01}
            value={(tier.amountCents / 100).toFixed(2)}
            onChange={(e) => {
              const euros = Number.parseFloat(e.target.value);
              onUpdateTier(tier.id, {
                amountCents: Number.isFinite(euros)
                  ? Math.round(euros * 100)
                  : 0,
              });
            }}
          />
        </label>
        {tier.amountCents > 0 ? (
          <div className={styles.cardGross}>
            <span className={styles.cardGrossArrow} aria-hidden>
              →
            </span>
            <div className={styles.cardGrossText}>
              <span className={styles.cardGrossLabel}>
                CB en ligne :{" "}
                {formatEuros(cardGrossCentsFromNet(tier.amountCents))}
              </span>
              <span className={styles.cardGrossFees}>
                dont {formatEuros(cardFeeCentsFromNet(tier.amountCents))}{" "}
                de frais
              </span>
            </div>
            <div className={styles.infoWrap}>
              <button
                type="button"
                className={styles.infoButton}
                aria-label="Pourquoi ce montant CB ?"
                aria-expanded={feeInfoOpenTierId === tier.id}
                aria-controls={`fee-info-${tier.id}`}
                onClick={(event) => {
                  event.stopPropagation();
                  onToggleFeeInfo(tier.id);
                }}
              >
                i
              </button>
              {feeInfoOpenTierId === tier.id ? (
                <div
                  id={`fee-info-${tier.id}`}
                  className={styles.infoPopover}
                  role="tooltip"
                >
                  {CARD_FEE_INFO}
                </div>
              ) : null}
            </div>
          </div>
        ) : null}
      </div>
      <button
        type="button"
        className={`${styles.ghostButton} ${styles.tierDelete}`}
        onClick={() => onRemoveTier(tier.id)}
        aria-label={`Supprimer ${tier.label}`}
      >
        Supprimer
      </button>
    </li>
  );
}

/** Section « Tarifs » : grille des paliers proposés aux membres. */
export function FeesTierList({
  tiers,
  onUpdateTier,
  onAddTier,
  onRemoveTier,
  onOpenCategoryLink,
}: FeesTierListProps) {
  const [feeInfoOpenTierId, setFeeInfoOpenTierId] = useState<string | null>(
    null,
  );
  const feeInfoRootRef = useRef<HTMLUListElement | null>(null);

  function toggleFeeInfo(tierId: string) {
    setFeeInfoOpenTierId((current) =>
      current === tierId ? null : tierId,
    );
  }

  useEffect(() => {
    if (!feeInfoOpenTierId) return;
    function onPointerDown(event: PointerEvent) {
      const root = feeInfoRootRef.current;
      if (!root) return;
      if (event.target instanceof Node && !root.contains(event.target)) {
        setFeeInfoOpenTierId(null);
      }
    }
    function onKeyDown(event: KeyboardEvent) {
      if (event.key === "Escape") setFeeInfoOpenTierId(null);
    }
    document.addEventListener("pointerdown", onPointerDown);
    document.addEventListener("keydown", onKeyDown);
    return () => {
      document.removeEventListener("pointerdown", onPointerDown);
      document.removeEventListener("keydown", onKeyDown);
    };
  }, [feeInfoOpenTierId]);

  return (
    <section
      className={`${panelStyles.panel} ${styles.section}`}
      data-tone="amber"
      aria-labelledby="fees-tiers"
    >
      <div className={styles.sectionHeader}>
        <div>
          <h2 id="fees-tiers" className={styles.sectionTitle}>
            Tarifs
          </h2>
          <p className={styles.sectionLead}>
            Grille des paliers proposés aux membres. Associez une catégorie
            sport pour l’application intelligente.
          </p>
        </div>
        <button
          type="button"
          className={styles.secondaryButton}
          onClick={onAddTier}
        >
          Ajouter un palier
        </button>
      </div>
      <ul className={styles.tierList} ref={feeInfoRootRef}>
        {tiers.map((tier, index) => (
          <TierRow
            key={tier.id}
            tier={tier}
            index={index}
            feeInfoOpenTierId={feeInfoOpenTierId}
            onToggleFeeInfo={toggleFeeInfo}
            onUpdateTier={onUpdateTier}
            onRemoveTier={onRemoveTier}
            onOpenCategoryLink={onOpenCategoryLink}
          />
        ))}
      </ul>
    </section>
  );
}
