"use client";

import { useState } from "react";

/** État des filtres secondaires du suivi cotisations (recherche + listes). */
export function useFeesTrackingFilters() {
  const [search, setSearch] = useState("");
  const [tierFilter, setTierFilter] = useState("all");
  const [sportCategoryFilters, setSportCategoryFilters] = useState<string[]>(
    [],
  );
  const [teamFilters, setTeamFilters] = useState<string[]>([]);

  function clearFilters() {
    setSearch("");
    setTierFilter("all");
    setSportCategoryFilters([]);
    setTeamFilters([]);
  }

  const hasActiveFilters =
    search.trim() !== "" ||
    tierFilter !== "all" ||
    sportCategoryFilters.length > 0 ||
    teamFilters.length > 0;

  return {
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
  };
}

/** Type de l'état renvoyé par `useFeesTrackingFilters`. */
export type FeesTrackingFilters = ReturnType<typeof useFeesTrackingFilters>;
