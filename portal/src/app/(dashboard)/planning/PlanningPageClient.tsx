"use client";

import { useBureauCapabilities } from "@/lib/auth/useBureauCapabilities";
import { isCoachTraining } from "@/lib/firebase/trainingService";
import { canOpenMatchLineup, matchLineupHref } from "@/lib/lineup/lineupAccess";
import {
  canEditMemberRsvp,
  canManageEvent,
  canManageEventAudience,
} from "@/lib/auth/permissions";
import { Suspense, useEffect, useMemo, useState } from "react";
import { useSearchParams } from "next/navigation";
import { DashboardSkeleton } from "@/components/dashboard/DashboardSkeleton";
import {
  PlanningCalendar,
  type CalendarView,
  type CreateEventDraft,
} from "@/components/dashboard/PlanningCalendar";
import { PlanningPageDialogs } from "@/components/dashboard/PlanningPageDialogs";
import { canManageEventConvocations } from "@/lib/planning/eventConvocations";
import {
  PlanningSidebar,
} from "@/components/dashboard/PlanningSidebar";
import {
  coachedTeamsForViewer,
  teamsVisibleToViewer,
} from "@/lib/auth/bureauPermissions";
import { useAuth } from "@/lib/firebase/AuthProvider";
import { useAsyncClubPageResource } from "@/components/common/useAsyncClubPageResource";
import { usePlanningChangeListener } from "@/lib/dashboard/usePlanningChangeListener";
import {
  ClubListenSets,
  useClubRealtimeReload,
  useIsPortalRouteActive,
} from "@/lib/dashboard/useClubRealtimeReload";
import type { ClubEventView } from "@/lib/firebase/eventService";
import {
  dateOnly,
  loadPlanningPageData,
} from "@/lib/firebase/eventService";
import type { PopoverAnchorRect } from "@/lib/planning/anchoredPopoverPosition";
import { buildGuestDirectoryFromPeople } from "@/lib/planning/eventGuestRows";
import { expandEventsToLabelBlocks } from "@/lib/planning/calendarEventBlocks";
import {
  useOptimisticEventRsvp,
  type SetRsvpOverride,
} from "@/lib/planning/useOptimisticEventRsvp";
import { eventVisibleToPlayer } from "@/lib/teams/viewerTeamScope";
import { usePlanningPageFilters } from "@/components/dashboard/usePlanningPageFilters";
import { usePlanningDeepLinks } from "@/components/dashboard/usePlanningDeepLinks";
import { getOwnMemberId } from "@/lib/firebase/memberRefs";
import introStyles from "@/components/dashboard/DashboardPageIntro.module.css";
import transitionStyles from "@/components/dashboard/DashboardPageTransition.module.css";
import styles from "./page.module.css";

const NO_EVENTS: ClubEventView[] = [];

/** Contenu page planning branché sur Firestore. */
function PlanningPageContent() {
  const { activeClub, user } = useAuth();
  const caps = useBureauCapabilities();
  // Planning de tout le club (droit `manageEvents`) ; sinon coach de ses
  // équipes selon les réglages coach du club.
  const plansWholeClub = caps.canManageEvents;
  const searchParams = useSearchParams();
  const initialEventId = searchParams.get("eventId");
  const selectAllTeams = searchParams.get("teams") === "all";

  const [view, setView] = useState<CalendarView>("week");
  const [cursor, setCursor] = useState(() => dateOnly(new Date()));
  const [selectedEvent, setSelectedEvent] = useState<ClubEventView | null>(null);
  const [selectedEventAnchor, setSelectedEventAnchor] =
    useState<PopoverAnchorRect | null>(null);
  const [selectedEventColor, setSelectedEventColor] = useState<string | null>(
    null,
  );
  const [createEventDraft, setCreateEventDraft] = useState<CreateEventDraft | null>(
    null,
  );
  const [linkedMemberId, setLinkedMemberId] = useState<string | null>(null);
  /** Événement dont on gère les convoqués (dialog dédié). */
  const [convocationsEvent, setConvocationsEvent] =
    useState<ClubEventView | null>(null);
  /** Événement dont on modifie les infos (dialog dédié). */
  const [editedEvent, setEditedEvent] = useState<ClubEventView | null>(null);

  const range = useMemo(() => {
    const month = cursor.getMonth();
    const year = cursor.getFullYear();
    return {
      start: new Date(year, month - 1, 1),
      end: new Date(year, month + 2, 0),
    };
  }, [cursor]);

  const { data, loading, refreshing, error, reload, reloadSilently } =
    useAsyncClubPageResource(
      activeClub,
      (club) =>
        loadPlanningPageData(club.id, {
          start: range.start,
          end: range.end,
        }),
      [range.start.getTime(), range.end.getTime()],
      "/planning",
    );
  const planningActive = useIsPortalRouteActive(["/planning"]);
  useClubRealtimeReload({
    clubId: activeClub?.id,
    collections: ClubListenSets.planning,
    onReload: reload,
    enabled: planningActive,
  });

  useEffect(() => {
    let cancelled = false;
    async function loadLinked() {
      if (!activeClub || !user) {
        setLinkedMemberId(null);
        return;
      }
      const id = await getOwnMemberId(activeClub.id, user.uid);
      if (!cancelled) setLinkedMemberId(id);
    }
    void loadLinked();
    return () => {
      cancelled = true;
    };
  }, [activeClub?.id, user?.uid]);

  /** Clé roster / RSVP du viewer : sa fiche vit à `members/{uid}`. */
  const viewerMemberId = user?.uid ?? null;

  const scopedTeams = useMemo(() => {
    if (!data) return [];
    return teamsVisibleToViewer({
      caps,
      uid: user?.uid ?? null,
      teams: data.teams,
    });
  }, [data, caps, user?.uid]);

  /**
   * Équipes où le viewer peut créer : toutes avec le droit planning, sinon
   * ses équipes si le club autorise ses coachs à créer.
   */
  const creatableTeams = useMemo(() => {
    if (!data) return [];
    if (plansWholeClub) return data.teams;
    if (caps.canCreateEvent) {
      return coachedTeamsForViewer({ access: caps.access, teams: data.teams });
    }
    return [];
  }, [data, plansWholeClub, caps.canCreateEvent, caps.access]);

  /** Droit planning, ou coach de toutes les équipes de l'événement ; à venir. */
  function canManageConvocationsOf(event: ClubEventView): boolean {
    if (!activeClub || !canManageEventConvocations(event)) return false;
    return canManageEventAudience(caps.access, event);
  }

  /** Droit planning, ou coach autorisé de toutes les équipes de l'événement. */
  function canEditEventOf(event: ClubEventView): boolean {
    if (!activeClub) return false;
    return canManageEvent(caps.access, event);
  }

  const scopedTeamIdSet = useMemo(
    () => new Set(scopedTeams.map((team) => team.id)),
    [scopedTeams],
  );

  const { hasNewEvents, resetFlag } = usePlanningChangeListener(
    activeClub?.id ?? null,
    scopedTeams.map((team) => team.id),
    planningActive,
  );

  /** Recharge les données et acquitte le flag de changement. */
  function handleRefresh() {
    resetFlag();
    reload();
  }

  useEffect(() => {
    if (!hasNewEvents) return;
    resetFlag();
    reload();
  }, [hasNewEvents, resetFlag, reload]);

  const { filters, setFilters, roleScopeReady } = usePlanningPageFilters({
    activeClub,
    data,
    plansWholeClub,
    scopedTeamIdSet,
  });

  const { events: clubEvents, setRsvpOverride } = useOptimisticEventRsvp(
    data?.events ?? NO_EVENTS,
  );

  /** Override RSVP local (calendrier + popover changent au clic). */
  const handleRsvpOptimistic: SetRsvpOverride = (eventId, memberIds, value) =>
    setRsvpOverride(eventId, memberIds, value);

  const visibleEvents = useMemo(() => {
    if (!data) return [];
    if (plansWholeClub) return clubEvents;
    return clubEvents.filter((event) =>
      eventVisibleToPlayer({
        event,
        viewerTeamIds: scopedTeamIdSet,
        memberId: viewerMemberId,
      }),
    );
  }, [data, clubEvents, plansWholeClub, scopedTeamIdSet, viewerMemberId]);

  const eventBlocks = useMemo(() => {
    if (!data || !roleScopeReady) return [];
    return expandEventsToLabelBlocks(
      visibleEvents,
      scopedTeams,
      plansWholeClub ? data.coaches : [],
      filters,
    );
  }, [data, filters, visibleEvents, scopedTeams, plansWholeClub, roleScopeReady]);

  const guestDirectory = useMemo(() => {
    if (!data) return {};
    return buildGuestDirectoryFromPeople([
      ...data.players,
      ...data.coaches,
      ...data.admins,
    ]);
  }, [data]);

  /** Garde le popover ouvert synchronisé après un reload (RSVP, édition, convocations). */
  useEffect(() => {
    if (!selectedEvent) return;
    const fresh = visibleEvents.find((event) => event.id === selectedEvent.id);
    if (!fresh) return;
    if (
      fresh.startsAt === selectedEvent.startsAt &&
      fresh.endsAt === selectedEvent.endsAt &&
      fresh.title === selectedEvent.title &&
      fresh.location === selectedEvent.location &&
      fresh.rsvpYes === selectedEvent.rsvpYes &&
      fresh.rsvpNo === selectedEvent.rsvpNo &&
      fresh.rsvpPending === selectedEvent.rsvpPending &&
      JSON.stringify(fresh.rsvpByMemberId) ===
        JSON.stringify(selectedEvent.rsvpByMemberId) &&
      JSON.stringify(fresh.excludedMemberIds) ===
        JSON.stringify(selectedEvent.excludedMemberIds) &&
      JSON.stringify(fresh.teamMemberIds) ===
        JSON.stringify(selectedEvent.teamMemberIds)
    ) {
      return;
    }
    setSelectedEvent(fresh);
  }, [visibleEvents, selectedEvent]);

  usePlanningDeepLinks({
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
  });

  const createEventPeople = useMemo(() => {
    if (!data) return [];
    if (!plansWholeClub) {
      const people = [...data.players, ...data.coaches].filter((person) =>
        creatableTeams.some(
          (team) =>
            team.playerIds.includes(person.id) ||
            team.coachIds.includes(person.id),
        ),
      );
      return people.sort((a, b) => a.name.localeCompare(b.name, "fr"));
    }
    return [...data.players, ...data.coaches, ...data.admins].sort((a, b) =>
      a.name.localeCompare(b.name, "fr"),
    );
  }, [data, plansWholeClub, creatableTeams]);

  function openCreateForDay(day: Date) {
    if (!caps.canCreateEvent) return;
    setCreateEventDraft({
      day,
      startTime: "18:00",
      endTime: "19:30",
      anchor: {
        left: 16,
        top: 120,
        right: 270,
        bottom: 180,
      },
    });
  }

  if (loading && !data) {
    return <DashboardSkeleton variant="planning" />;
  }

  return (
    <div className={styles.pageRoot}>
      {error ? (
        <p className={introStyles.lead} role="alert">
          {error}
        </p>
      ) : null}

      {data ? (
        <div
          className={`${styles.layout}${refreshing ? ` ${transitionStyles.refreshing}` : ""}`}
        >
          <PlanningSidebar
            cursor={cursor}
            selectedDay={cursor}
            teams={scopedTeams}
            coaches={plansWholeClub ? data.coaches : []}
            categories={
              plansWholeClub
                ? data.categories
                : Array.from(
                    new Set(
                      scopedTeams
                        .map((team) => team.category.trim())
                        .filter(Boolean),
                    ),
                  ).sort((a, b) => a.localeCompare(b, "fr"))
            }
            filters={filters}
            onFiltersChange={(next) => {
              if (plansWholeClub) {
                setFilters(next);
                return;
              }
              setFilters({
                teamIds: next.teamIds.filter((id) => scopedTeamIdSet.has(id)),
                coachIds: [],
                categories: [],
                playerIds: [],
              });
            }}
            onCursorChange={setCursor}
            onDaySelect={(day) => {
              setCursor(day);
              setView("day");
            }}
            onCreateClick={() => openCreateForDay(cursor)}
            canCreate={caps.canCreateEvent}
            teamsOnlyFilters={!caps.isStaff}
            onRefresh={handleRefresh}
            refreshing={refreshing}
            hasNewData={hasNewEvents}
            accentColor={activeClub?.brandColorHex?.split("+")?.[0] ?? undefined}
          />

          <div className={styles.mainPane}>
            <PlanningCalendar
              eventBlocks={eventBlocks}
              view={view}
              cursor={cursor}
              onViewChange={setView}
              onCursorChange={setCursor}
              onSelectDay={setCursor}
              onSelectEvent={(event, anchor, color) => {
                setSelectedEvent(event);
                setSelectedEventAnchor(anchor);
                setSelectedEventColor(color);
              }}
              onCreateEvent={
                caps.canCreateEvent
                  ? setCreateEventDraft
                  : () => undefined
              }
              pendingCreate={caps.canCreateEvent ? createEventDraft : null}
              viewerMemberIds={viewerMemberId ? [viewerMemberId] : []}
            />
          </div>
        </div>
      ) : null}

      <PlanningPageDialogs
        club={activeClub}
        selectedEvent={selectedEvent}
        selectedEventAnchor={selectedEventAnchor}
        selectedEventColor={selectedEventColor}
        onCloseSelectedEvent={() => {
          setSelectedEvent(null);
          setSelectedEventAnchor(null);
          setSelectedEventColor(null);
        }}
        canSendPush={Boolean(
          activeClub &&
            selectedEvent &&
            canManageEventAudience(caps.access, selectedEvent),
        )}
        canEditMemberRsvp={Boolean(
          selectedEvent && canEditMemberRsvp(caps.access, selectedEvent),
        )}
        canManageConvocations={Boolean(
          selectedEvent && canManageConvocationsOf(selectedEvent),
        )}
        canEditEvent={Boolean(selectedEvent && canEditEventOf(selectedEvent))}
        prepareHref={
          selectedEvent &&
          isCoachTraining(selectedEvent, new Set(caps.access.coachTeamIds))
            ? `/sessions?event=${encodeURIComponent(selectedEvent.id)}`
            : null
        }
        lineupHref={
          selectedEvent &&
          canOpenMatchLineup(selectedEvent, new Set(caps.access.coachTeamIds), activeClub?.sport)
            ? matchLineupHref(selectedEvent.id, selectedEvent.teamIds[0])
            : null
        }
        scopedTeams={scopedTeams}
        linkedMemberId={linkedMemberId}
        onRsvpOptimistic={handleRsvpOptimistic}
        onRsvpUpdated={reloadSilently}
        onOpenEdit={setEditedEvent}
        onOpenConvocations={setConvocationsEvent}
        onLifecycleDone={() => {
          setSelectedEvent(null);
          setSelectedEventAnchor(null);
          setSelectedEventColor(null);
          void handleRefresh();
        }}
        editedEvent={editedEvent}
        onCloseEditedEvent={() => setEditedEvent(null)}
        onSaved={handleRefresh}
        convocationsEvent={convocationsEvent}
        onCloseConvocations={() => setConvocationsEvent(null)}
        hasData={Boolean(data)}
        teams={data?.teams ?? []}
        guestDirectory={guestDirectory}
        createEventDraft={createEventDraft}
        canCreate={caps.canCreateEvent}
        creatorId={user?.uid ?? null}
        creatableTeams={creatableTeams}
        categories={
          plansWholeClub
            ? (data?.categories ?? [])
            : Array.from(
                new Set(
                  creatableTeams
                    .map((team) => team.category.trim())
                    .filter(Boolean),
                ),
              ).sort((a, b) => a.localeCompare(b, "fr"))
        }
        people={createEventPeople}
        seasonEndDate={data?.seasonEndDate ?? null}
        onCloseCreate={() => setCreateEventDraft(null)}
        onCreated={reload}
      />
    </div>
  );
}

/** Client planning (Suspense pour searchParams). */
export function PlanningPageClient() {
  return (
    <Suspense
      fallback={
        <div className={styles.pageRoot}>
          <DashboardSkeleton variant="planning" />
        </div>
      }
    >
      <PlanningPageContent />
    </Suspense>
  );
}
