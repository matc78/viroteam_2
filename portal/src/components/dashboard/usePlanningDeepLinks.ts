"use client";

import { useEffect } from "react";
import { usePathname, useRouter } from "next/navigation";
import type { CalendarView } from "@/components/dashboard/PlanningCalendar";
import type { PlanningSidebarFilters } from "@/components/dashboard/PlanningSidebar";
import type { ClubEventView, TeamOption } from "@/lib/firebase/eventService";
import {
  dateOnly,
  getClubEvent,
} from "@/lib/firebase/eventService";
import type { PopoverAnchorRect } from "@/lib/planning/anchoredPopoverPosition";
import { findEventBlockAnchor } from "@/lib/planning/anchoredPopoverPosition";
import { colorForFilter } from "@/lib/planning/calendarColors";
import { eventVisibleToPlayer } from "@/lib/teams/viewerTeamScope";

type UsePlanningDeepLinksParams = {
  activeClub: { id: string } | null | undefined;
  /** Données page planning (le hook n'utilise que `teams`). */
  data: { teams: TeamOption[] } | null;
  planningActive: boolean;
  /** Query params deep-link : `?eventId=` et `?teams=all`. */
  initialEventId: string | null;
  selectAllTeams: boolean;
  roleScopeReady: boolean;
  visibleEvents: ClubEventView[];
  scopedTeams: TeamOption[];
  scopedTeamIdSet: Set<string>;
  plansWholeClub: boolean;
  viewerMemberId: string | null;
  setCursor: (cursor: Date) => void;
  setView: (view: CalendarView) => void;
  setSelectedEvent: (event: ClubEventView | null) => void;
  setSelectedEventAnchor: (anchor: PopoverAnchorRect | null) => void;
  setSelectedEventColor: (color: string | null) => void;
  setFilters: (filters: PlanningSidebarFilters) => void;
};

/**
 * Deep-links de la page planning (`?eventId=`, `?teams=all`) : application
 * unique puis nettoyage des query params. Garde-fou keep-alive : ne jamais
 * stripper hors `/planning`.
 */
export function usePlanningDeepLinks({
  activeClub,
  data,
  planningActive,
  initialEventId,
  selectAllTeams,
  roleScopeReady,
  visibleEvents,
  scopedTeams,
  scopedTeamIdSet,
  plansWholeClub,
  viewerMemberId,
  setCursor,
  setView,
  setSelectedEvent,
  setSelectedEventAnchor,
  setSelectedEventColor,
  setFilters,
}: UsePlanningDeepLinksParams) {
  const router = useRouter();
  const pathname = usePathname();

  /**
   * Nettoie les query params deep-link après application.
   * Garde-fou keep-alive : ne jamais stripper hors `/planning`
   * (`?eventId=` / `?teams=all` ne concernent que cette page).
   */
  function clearPlanningDeepLinkParams() {
    if (!planningActive) return;
    router.replace(pathname, { scroll: false });
  }

  useEffect(() => {
    if (!planningActive) return;
    if (!data || !selectAllTeams || !roleScopeReady) return;
    if (initialEventId) return;

    setView("week");
    setFilters({
      teamIds: scopedTeams.map((team) => team.id),
      coachIds: [],
      categories: [],
      playerIds: [],
    });
    clearPlanningDeepLinkParams();
    // eslint-disable-next-line react-hooks/exhaustive-deps -- clear once per searchParams token
  }, [
    planningActive,
    data,
    selectAllTeams,
    initialEventId,
    pathname,
    roleScopeReady,
    scopedTeams,
  ]);

  useEffect(() => {
    if (!planningActive) return;
    if (!data || !initialEventId || !activeClub || !roleScopeReady) return;

    let cancelled = false;

    async function applyEventDeepLink() {
      let matchedEvent =
        visibleEvents.find((event) => event.id === initialEventId) ?? null;

      if (!matchedEvent) {
        matchedEvent = await getClubEvent(
          activeClub!.id,
          initialEventId!,
          data!.teams,
        );
        if (cancelled) return;
        if (!matchedEvent) {
          clearPlanningDeepLinkParams();
          return;
        }
        if (!plansWholeClub) {
          const allowed = eventVisibleToPlayer({
            event: matchedEvent,
            viewerTeamIds: scopedTeamIdSet,
            memberId: viewerMemberId,
          });
          if (!allowed) {
            clearPlanningDeepLinkParams();
            return;
          }
        }
      }

      const eventDay = dateOnly(new Date(matchedEvent.startsAt));
      setCursor(eventDay);
      setView("week");
      setSelectedEvent(matchedEvent);
      setSelectedEventAnchor(null);
      setSelectedEventColor(
        matchedEvent.teamIds[0]
          ? colorForFilter("team", matchedEvent.teamIds[0])
          : null,
      );
      setFilters({
        teamIds:
          matchedEvent.teamIds.length > 0
            ? matchedEvent.teamIds.filter((id) => scopedTeamIdSet.has(id))
            : scopedTeams.map((team) => team.id),
        coachIds: [],
        categories: [],
        playerIds: [],
      });
      clearPlanningDeepLinkParams();
      // Ancre après paint du calendrier (bloc visible).
      requestAnimationFrame(() => {
        if (cancelled) return;
        setSelectedEventAnchor(findEventBlockAnchor(matchedEvent.id));
      });
    }

    void applyEventDeepLink();
    return () => {
      cancelled = true;
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps -- apply once per eventId query
  }, [
    planningActive,
    data,
    initialEventId,
    activeClub?.id,
    pathname,
    roleScopeReady,
    visibleEvents,
    scopedTeamIdSet,
    scopedTeams,
    plansWholeClub,
    viewerMemberId,
  ]);
}
