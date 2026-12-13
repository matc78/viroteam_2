"use client";

import { useEffect, useState } from "react";
import type { PlanningSidebarFilters } from "@/components/dashboard/PlanningSidebar";
import type { PlanningPageData } from "@/lib/firebase/eventService";
import {
  arePlanningFiltersEqual,
  emptyPlanningFilters,
  readPlanningFilters,
  resolveAdminPlanningFilters,
  writePlanningFilters,
} from "@/lib/planning/planningFiltersStorage";

type UsePlanningPageFiltersParams = {
  activeClub: { id: string } | null | undefined;
  data: PlanningPageData | null;
  /** Planning de tout le club (droit `manageEvents`). */
  plansWholeClub: boolean;
  /** Équipes visibles par le viewer (portée coach / joueur). */
  scopedTeamIdSet: Set<string>;
};

/**
 * Filtres de la barre latérale planning : état, chargement par club,
 * restriction de portée selon le rôle (admin / coach) et persistance.
 */
export function usePlanningPageFilters({
  activeClub,
  data,
  plansWholeClub,
  scopedTeamIdSet,
}: UsePlanningPageFiltersParams) {
  const [filters, setFilters] = useState<PlanningSidebarFilters>(emptyPlanningFilters);
  /** Club auquel `filters` appartient — évite d'écrire le state A sous la clé B. */
  const [filtersClubId, setFiltersClubId] = useState<string | null>(null);
  const [roleScopeReady, setRoleScopeReady] = useState(false);

  useEffect(() => {
    if (!activeClub) {
      setFilters(emptyPlanningFilters());
      setFiltersClubId(null);
      setRoleScopeReady(false);
      return;
    }
    setFilters(readPlanningFilters(activeClub.id));
    setFiltersClubId(activeClub.id);
    setRoleScopeReady(false);
  }, [activeClub?.id]);

  useEffect(() => {
    if (!activeClub || filtersClubId !== activeClub.id || !data) return;
    if (plansWholeClub) {
      const next = resolveAdminPlanningFilters(filters, {
        teamIds: new Set(data.teams.map((team) => team.id)),
        coachIds: new Set(data.coaches.map((coach) => coach.id)),
        categories: new Set(data.categories),
      });
      if (!arePlanningFiltersEqual(filters, next)) {
        setFilters(next);
      }
      setRoleScopeReady(true);
      return;
    }

    const allowedTeamIds = scopedTeamIdSet;
    const nextTeamIds =
      filters.teamIds.length > 0
        ? filters.teamIds.filter((id) => allowedTeamIds.has(id))
        : [...allowedTeamIds];
    const forced: PlanningSidebarFilters = {
      teamIds:
        nextTeamIds.length > 0 ? nextTeamIds : [...allowedTeamIds],
      coachIds: [],
      categories: [],
      playerIds: [],
    };
    if (!arePlanningFiltersEqual(filters, forced)) {
      setFilters(forced);
    }
    setRoleScopeReady(true);
  }, [
    activeClub,
    data,
    filters,
    filtersClubId,
    plansWholeClub,
    scopedTeamIdSet,
  ]);

  useEffect(() => {
    if (!activeClub || filtersClubId !== activeClub.id) return;
    writePlanningFilters(activeClub.id, filters);
  }, [activeClub, filters, filtersClubId]);

  return { filters, setFilters, roleScopeReady };
}
