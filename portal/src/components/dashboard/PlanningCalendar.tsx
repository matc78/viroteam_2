"use client";

import {
  AnimatePresence,
  motion,
} from "framer-motion";
import { useState } from "react";
import type { ClubEventView } from "@/lib/firebase/eventService";
import {
  buildWeekDays,
  dateOnly,
  formatCalendarPeriodLabel,
  formatDateId,
} from "@/lib/firebase/eventService";
import type { CalendarEventBlock } from "@/lib/planning/calendarEventBlocks";
import type { PopoverAnchorRect } from "@/lib/planning/anchoredPopoverPosition";
import { Icon } from "@/components/ui/icons";
import { MonthView } from "./MonthView";
import { TimeGridView } from "./TimeGridView";
import {
  DEFAULT_MONTH_START,
  DEFAULT_MONTH_END,
  shiftCursor,
} from "./planningCalendarUtils";
import styles from "./PlanningCalendar.module.css";

export type CalendarView = "month" | "week" | "day";

/** Brouillon de création d'événement (jour + plage horaire). */
export type CreateEventDraft = {
  day: Date;
  startTime: string;
  endTime: string;
  /** Rectangle d'ancrage (sélection / cellule) en coordonnées viewport. */
  anchor: PopoverAnchorRect;
};

/** Props du calendrier planning style agenda. */
type PlanningCalendarProps = {
  /** Blocs agenda (1 événement × N labels sélectionnés). */
  eventBlocks: CalendarEventBlock[];
  view: CalendarView;
  cursor: Date;
  onViewChange: (view: CalendarView) => void;
  onCursorChange: (cursor: Date) => void;
  onSelectEvent: (
    event: ClubEventView,
    anchor: PopoverAnchorRect,
    color: string,
  ) => void;
  onSelectDay: (day: Date) => void;
  /** Ouverture création d'événement (mois / semaine / jour). */
  onCreateEvent: (draft: CreateEventDraft) => void;
  /** Brouillon ouvert : conserve le fantôme de sélection. */
  pendingCreate?: CreateEventDraft | null;
  /**
   * Ids de fiche du viewer (son uid, ses enfants) pour filled/outline RSVP.
   * Absent ou vide → style par défaut sur tous les blocs.
   */
  viewerMemberIds?: string[];
};

/** Calendrier fluide mois / semaine / jour (style agenda). */
export function PlanningCalendar({
  eventBlocks,
  view,
  cursor,
  onViewChange,
  onCursorChange,
  onSelectEvent,
  onSelectDay,
  onCreateEvent,
  pendingCreate = null,
  viewerMemberIds = [],
}: PlanningCalendarProps) {
  const today = dateOnly(new Date());
  const periodLabel = formatCalendarPeriodLabel(cursor, view);
  const motionKey = `${view}-${formatDateId(cursor)}`;
  const [scrollToNowNonce, setScrollToNowNonce] = useState(0);

  function goToToday() {
    onCursorChange(dateOnly(new Date()));
    if (view === "month") onViewChange("week");
    setScrollToNowNonce((current) => current + 1);
  }

  return (
    <section className={styles.calendar} aria-label="Calendrier planning">
      <header className={styles.toolbar}>
        <div className={styles.navGroup}>
          <button
            type="button"
            className={styles.todayButton}
            onClick={goToToday}
          >
            Aujourd&apos;hui
          </button>
          <div className={styles.arrowGroup}>
            <button
              type="button"
              className={styles.iconButton}
              aria-label="Période précédente"
              onClick={() => onCursorChange(shiftCursor(cursor, view, -1))}
            >
              <Icon name="chevronLeft" size={18} />
            </button>
            <button
              type="button"
              className={styles.iconButton}
              aria-label="Période suivante"
              onClick={() => onCursorChange(shiftCursor(cursor, view, 1))}
            >
              <Icon name="chevronRight" size={18} />
            </button>
          </div>
          <h2 className={styles.periodLabel}>{periodLabel}</h2>
        </div>

        <div className={styles.viewSwitch} role="group" aria-label="Mode d'affichage">
          {(
            [
              { id: "month", label: "Mois" },
              { id: "week", label: "Semaine" },
              { id: "day", label: "Jour" },
            ] as const
          ).map((option) => (
            <button
              key={option.id}
              type="button"
              className={styles.viewButton}
              data-active={view === option.id ? "true" : "false"}
              aria-pressed={view === option.id}
              onClick={() => onViewChange(option.id)}
            >
              {option.label}
            </button>
          ))}
        </div>
      </header>

      <div className={styles.viewport}>
        <AnimatePresence mode="wait" initial={false}>
          <motion.div
            key={motionKey}
            className={styles.viewPane}
            initial={{ opacity: 0, y: 10 }}
            animate={{ opacity: 1, y: 0 }}
            // Sortie courte : `mode="wait"` l’enchaîne avant chaque entrée.
            exit={{ opacity: 0, y: -8, transition: { duration: 0.1 } }}
            transition={{ duration: 0.18, ease: [0.22, 1, 0.36, 1] }}
          >
            {view === "month" ? (
              <MonthView
                cursor={cursor}
                today={today}
                eventBlocks={eventBlocks}
                viewerMemberIds={viewerMemberIds}
                pendingDayKey={
                  pendingCreate ? formatDateId(pendingCreate.day) : null
                }
                onSelectDay={(day, anchor) =>
                  onCreateEvent({
                    day,
                    startTime: DEFAULT_MONTH_START,
                    endTime: DEFAULT_MONTH_END,
                    anchor,
                  })
                }
                onSelectEvent={onSelectEvent}
              />
            ) : null}

            {view === "week" ? (
              <TimeGridView
                days={buildWeekDays(cursor)}
                today={today}
                eventBlocks={eventBlocks}
                viewerMemberIds={viewerMemberIds}
                pendingCreate={pendingCreate}
                scrollToNowNonce={scrollToNowNonce}
                onSelectDay={(day) => {
                  onSelectDay(day);
                  onCursorChange(day);
                  onViewChange("day");
                }}
                onSelectEvent={onSelectEvent}
                onCreateEvent={onCreateEvent}
              />
            ) : null}

            {view === "day" ? (
              <TimeGridView
                days={[dateOnly(cursor)]}
                today={today}
                eventBlocks={eventBlocks}
                viewerMemberIds={viewerMemberIds}
                pendingCreate={pendingCreate}
                scrollToNowNonce={scrollToNowNonce}
                onSelectDay={onSelectDay}
                onSelectEvent={onSelectEvent}
                onCreateEvent={onCreateEvent}
                singleDay
              />
            ) : null}
          </motion.div>
        </AnimatePresence>
      </div>
    </section>
  );
}
