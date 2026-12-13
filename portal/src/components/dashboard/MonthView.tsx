"use client";

import { useRef } from "react";
import type { ClubEventView } from "@/lib/firebase/eventService";
import { buildMonthGrid, formatEventTime, formatDateId } from "@/lib/firebase/eventService";
import type { CalendarEventBlock } from "@/lib/planning/calendarEventBlocks";
import type { PopoverAnchorRect } from "@/lib/planning/anchoredPopoverPosition";
import { rectFromElement } from "@/lib/planning/anchoredPopoverPosition";
import {
  resolveViewerEventFill,
  viewerEventFillAttr,
} from "@/lib/planning/viewerEventFill";
import { FadeScrollArea } from "@/components/dashboard/FadeScrollArea";
import type { CreateEventDraft } from "./PlanningCalendar";
import {
  WEEKDAY_SHORT_FORMAT,
  blockColorStyle,
  blocksForDay,
  formatEventBlockTitle,
  isSameDay,
} from "./planningCalendarUtils";
import styles from "./PlanningCalendar.module.css";

type MonthViewProps = {
  cursor: Date;
  today: Date;
  eventBlocks: CalendarEventBlock[];
  viewerMemberIds: string[];
  pendingDayKey: string | null;
  onSelectDay: (day: Date, anchor: CreateEventDraft["anchor"]) => void;
  onSelectEvent: (
    event: ClubEventView,
    anchor: PopoverAnchorRect,
    color: string,
  ) => void;
};

/** Vue mois : grille de cellules avec puces d'événements (3 max / jour). */
export function MonthView({
  cursor,
  today,
  eventBlocks,
  viewerMemberIds,
  pendingDayKey,
  onSelectDay,
  onSelectEvent,
}: MonthViewProps) {
  const days = buildMonthGrid(cursor);
  const currentMonth = cursor.getMonth();
  const monthScrollRef = useRef<HTMLDivElement>(null);

  return (
    <FadeScrollArea
      className={styles.monthGridWrap}
      viewportClassName={styles.monthGrid}
      scrollRef={monthScrollRef}
    >
      <div className={styles.weekdayRow}>
        {days.slice(0, 7).map((day) => (
          <div key={day.getDay()} className={styles.weekdayCell}>
            {WEEKDAY_SHORT_FORMAT.format(day)}
          </div>
        ))}
      </div>
      <div className={styles.monthBody}>
        {days.map((day) => {
          const dayBlocks = blocksForDay(eventBlocks, day);
          const inMonth = day.getMonth() === currentMonth;
          const isToday = isSameDay(day, today);
          const dayKey = formatDateId(day);
          const visibleBlocks = dayBlocks.slice(0, 3);
          const overflow = dayBlocks.length - visibleBlocks.length;

          return (
            <div
              key={dayKey}
              className={styles.monthCell}
              data-outside={inMonth ? "false" : "true"}
              data-today={isToday ? "true" : "false"}
              data-pending={pendingDayKey === dayKey ? "true" : "false"}
              role="button"
              tabIndex={0}
              onClick={(mouseEvent) => {
                const rect = (
                  mouseEvent.currentTarget as HTMLElement
                ).getBoundingClientRect();
                onSelectDay(day, {
                  left: rect.left,
                  top: rect.top,
                  right: rect.right,
                  bottom: rect.bottom,
                });
              }}
              onKeyDown={(keyboardEvent) => {
                if (keyboardEvent.key === "Enter" || keyboardEvent.key === " ") {
                  keyboardEvent.preventDefault();
                  const rect = (
                    keyboardEvent.currentTarget as HTMLElement
                  ).getBoundingClientRect();
                  onSelectDay(day, {
                    left: rect.left,
                    top: rect.top,
                    right: rect.right,
                    bottom: rect.bottom,
                  });
                }
              }}
            >
              <span className={styles.monthDayNumber}>{day.getDate()}</span>
              <div className={styles.monthEvents}>
                {visibleBlocks.map((block) => {
                  const displayTitle = formatEventBlockTitle(block.event);
                  const rsvpFill = viewerEventFillAttr(
                    resolveViewerEventFill({
                      teamMemberIds: block.event.teamMemberIds,
                      rsvpByMemberId: block.event.rsvpByMemberId,
                      viewerMemberIds,
                    }),
                  );
                  return (
                  <button
                    key={block.blockId}
                    type="button"
                    className={styles.monthChip}
                    data-event-id={block.event.id}
                    data-colored="true"
                    data-rsvp-fill={rsvpFill}
                    style={blockColorStyle(block)}
                    title={`${formatEventTime(block.event.startsAt)} · ${displayTitle}`}
                    onClick={(mouseEvent) => {
                      mouseEvent.stopPropagation();
                      onSelectEvent(
                        block.event,
                        rectFromElement(mouseEvent.currentTarget),
                        block.color,
                      );
                    }}
                  >
                    <span className={styles.monthChipTime}>
                      {formatEventTime(block.event.startsAt)}
                    </span>
                    <span className={styles.monthChipTitle}>{displayTitle}</span>
                  </button>
                  );
                })}
                {overflow > 0 ? (
                  <span className={styles.monthMore}>+{overflow}</span>
                ) : null}
              </div>
            </div>
          );
        })}
      </div>
    </FadeScrollArea>
  );
}
