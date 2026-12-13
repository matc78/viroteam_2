"use client";

import type { Dispatch, SetStateAction } from "react";
import type { FeesTrackingData } from "@/lib/dashboard/feesTracking";
import { FadeScrollArea } from "@/components/dashboard/FadeScrollArea";
import { FeesMultiFilter } from "./FeesMultiFilter";
import { PlanningSelect } from "./PlanningSelect";
import type { FeesTrackingFilters } from "./useFeesTrackingFilters";
import type { FeesStatusView } from "./feesTrackingView";
import styles from "./FeesTrackingPanel.module.css";

type FeesTrackingToolbarProps = {
  data: FeesTrackingData;
  filters: FeesTrackingFilters;
  statusView: FeesStatusView;
  onStatusViewToggle: Dispatch<SetStateAction<FeesStatusView>>;
};

/** Barre de filtres du suivi cotisations : recherche, listes, puces actives. */
export function FeesTrackingToolbar({
  data,
  filters,
  statusView,
  onStatusViewToggle,
}: FeesTrackingToolbarProps) {
  const {
    search,
    setSearch,
    tierFilter,
    setTierFilter,
    sportCategoryFilters,
    setSportCategoryFilters,
    teamFilters,
    setTeamFilters,
    clearFilters,
    hasActiveFilters,
  } = filters;

  return (
    <>
      <FadeScrollArea
        className={styles.toolbarWrap}
        viewportClassName={styles.toolbar}
        axis="horizontal"
      >
        <div className={styles.filters}>
          <label
            className={`${styles.field} ${styles.fieldSearch}`}
            data-active={search.trim() ? "true" : undefined}
          >
            <span className={styles.label}>Recherche</span>
            <input
              className={styles.input}
              type="search"
              value={search}
              placeholder="Nom du membre…"
              onChange={(event) => setSearch(event.target.value)}
            />
          </label>

          <label
            className={styles.field}
            data-active={tierFilter !== "all" ? "true" : undefined}
          >
            <span className={styles.label}>Cotisation</span>
            <PlanningSelect
              id="fees-filter-tier"
              value={tierFilter}
              aria-label="Filtrer par catégorie de cotisation"
              options={[
                { value: "all", label: "Toutes" },
                ...data.season.tiers.map((tier) => ({
                  value: tier.tierId,
                  label: tier.label,
                })),
              ]}
              onChange={setTierFilter}
            />
          </label>

          <FeesMultiFilter
            id="fees-filter-sport-category"
            label="Catégorie"
            value={sportCategoryFilters}
            aria-label="Filtrer par catégories du sport"
            options={data.sportCategories.map((category) => ({
              value: category,
              label: category,
            }))}
            onChange={setSportCategoryFilters}
          />

          <FeesMultiFilter
            id="fees-filter-team"
            label="Équipe"
            value={teamFilters}
            aria-label="Filtrer par équipes"
            options={data.teams.map((team) => ({
              value: team.id,
              label: team.name,
            }))}
            onChange={setTeamFilters}
          />
        </div>

        <div className={styles.toolbarActions}>
          {hasActiveFilters ? (
            <button
              type="button"
              className={styles.clearFiltersButton}
              onClick={clearFilters}
              title="Annuler les filtres"
              aria-label="Annuler les filtres"
            >
              <svg
                className={styles.clearFiltersIcon}
                viewBox="0 0 256 256"
                aria-hidden="true"
              >
                <path
                  fill="currentColor"
                  d="M205.66 194.34a8 8 0 0 1-11.32 11.32L128 139.31l-66.34 66.35a8 8 0 0 1-11.32-11.32L116.69 128 50.34 61.66a8 8 0 0 1 11.32-11.32L128 116.69l66.34-66.35a8 8 0 0 1 11.32 11.32L139.31 128Z"
                />
              </svg>
            </button>
          ) : null}

          <button
            type="button"
            className={styles.toggleButton}
            aria-pressed={statusView === "all"}
            onClick={() =>
              onStatusViewToggle((current) =>
                current === "all" ? "pending" : "all",
              )
            }
          >
            {statusView === "all"
              ? "Voir seulement à traiter"
              : "Voir tous les membres"}
          </button>
        </div>
      </FadeScrollArea>

      {sportCategoryFilters.length > 0 || teamFilters.length > 0 ? (
        <div className={styles.activeChips} aria-label="Filtres actifs">
          {sportCategoryFilters.map((category) => (
            <button
              key={`cat-${category}`}
              type="button"
              className={styles.chip}
              onClick={() =>
                setSportCategoryFilters((current) =>
                  current.filter((item) => item !== category),
                )
              }
              title={`Retirer ${category}`}
            >
              <span>Catégorie · {category}</span>
              <span className={styles.chipRemove} aria-hidden="true">
                ×
              </span>
            </button>
          ))}
          {teamFilters.map((teamId) => {
            const teamName =
              data.teams.find((team) => team.id === teamId)?.name ?? teamId;
            return (
              <button
                key={`team-${teamId}`}
                type="button"
                className={styles.chip}
                onClick={() =>
                  setTeamFilters((current) =>
                    current.filter((item) => item !== teamId),
                  )
                }
                title={`Retirer ${teamName}`}
              >
                <span>Équipe · {teamName}</span>
                <span className={styles.chipRemove} aria-hidden="true">
                  ×
                </span>
              </button>
            );
          })}
          <button
            type="button"
            className={styles.clearAllChips}
            onClick={clearFilters}
          >
            Tout effacer
          </button>
        </div>
      ) : null}
    </>
  );
}
