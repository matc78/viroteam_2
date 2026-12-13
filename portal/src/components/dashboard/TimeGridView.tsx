"use client";

import {
  useCallback,
  useEffect,
  useLayoutEffect,
  useMemo,
  useRef,
  useState,
  type PointerEvent as ReactPointerEvent,
} from "react";
import type { ClubEventView } from "@/lib/firebase/eventService";
import {
  dateOnly,
  formatDateId,
} from "@/lib/firebase/eventService";
import type { CalendarEventBlock } from "@/lib/planning/calendarEventBlocks";
import type { PopoverAnchorRect } from "@/lib/planning/anchoredPopoverPosition";
import { FadeScrollArea } from "@/components/dashboard/FadeScrollArea";
import type { CreateEventDraft } from "./PlanningCalendar";
import { DayColumnEvents } from "./DayColumnEvents";
import {
  DEFAULT_CLICK_DURATION_MINUTES,
  HOUR_END,
  HOUR_ROW_REM,
  HOUR_START,
  HOURS,
  SLOT_MINUTES,
  TOTAL_MINUTES,
  WEEKDAY_SHORT_FORMAT,
  blocksForDay,
  buildAnchorFromColumn,
  isSameDay,
  minutesToTimeLabel,
  snapPointerToMinutes,
  timeLabelToMinutesFromStart,
} from "./planningCalendarUtils";
import styles from "./PlanningCalendar.module.css";

type TimeGridViewProps = {
  days: Date[];
  today: Date;
  eventBlocks: CalendarEventBlock[];
  viewerMemberIds: string[];
  pendingCreate?: CreateEventDraft | null;
  /** Incrémente pour recentrer sur l'heure actuelle (ex. bouton Aujourd'hui). */
  scrollToNowNonce?: number;
  onSelectDay: (day: Date) => void;
  onSelectEvent: (
    event: ClubEventView,
    anchor: PopoverAnchorRect,
    color: string,
  ) => void;
  onCreateEvent: (draft: CreateEventDraft) => void;
  singleDay?: boolean;
};

type SelectionRange = {
  dayKey: string;
  startMinutes: number;
  endMinutes: number;
};

type DragSession = {
  day: Date;
  dayKey: string;
  originMinutes: number;
  currentMinutes: number;
  pointerId: number;
  moved: boolean;
};

/** Grille horaire (vues semaine et jour) avec sélection à la souris. */
export function TimeGridView({
  days,
  today,
  eventBlocks,
  viewerMemberIds,
  pendingCreate = null,
  scrollToNowNonce = 0,
  onSelectDay,
  onSelectEvent,
  onCreateEvent,
  singleDay = false,
}: TimeGridViewProps) {
  const [selection, setSelection] = useState<SelectionRange | null>(null);
  const [now, setNow] = useState(() => new Date());
  const dragRef = useRef<DragSession | null>(null);
  const columnRefs = useRef<Map<string, HTMLDivElement>>(new Map());
  const scrollRef = useRef<HTMLDivElement>(null);

  const clearDrag = useCallback(() => {
    dragRef.current = null;
    setSelection(null);
  }, []);

  /** Centre le viewport verticalement sur l'heure courante. */
  const scrollToCurrentTime = useCallback((instant = false) => {
    const scrollElement = scrollRef.current;
    if (!scrollElement) return;

    const rootFontSize = Number.parseFloat(
      getComputedStyle(document.documentElement).fontSize || "16",
    );
    const hourHeightPx =
      HOUR_ROW_REM * (Number.isFinite(rootFontSize) ? rootFontSize : 16);
    const header = scrollElement.querySelector<HTMLElement>(
      `.${styles.timeGridHeader}`,
    );
    const headerHeight = header?.offsetHeight ?? 0;
    const current = new Date();
    const minutes = current.getHours() * 60 + current.getMinutes();
    const offsetInBody =
      (minutes / TOTAL_MINUTES) * (hourHeightPx * (HOUR_END - HOUR_START));
    const target =
      headerHeight + offsetInBody - scrollElement.clientHeight / 2;

    scrollElement.scrollTo({
      top: Math.max(0, target),
      behavior: instant ? "auto" : "smooth",
    });
  }, []);

  useLayoutEffect(() => {
    const frameId = window.requestAnimationFrame(() => {
      scrollToCurrentTime(scrollToNowNonce === 0);
    });
    return () => window.cancelAnimationFrame(frameId);
  }, [scrollToCurrentTime, scrollToNowNonce, days.length, singleDay]);

  useEffect(() => {
    function tick() {
      setNow(new Date());
    }
    const msToNextMinute =
      (60 - new Date().getSeconds()) * 1000 - new Date().getMilliseconds();
    const timeoutId = window.setTimeout(() => {
      tick();
    }, Math.max(msToNextMinute, 0));
    const intervalId = window.setInterval(tick, 60_000);
    return () => {
      window.clearTimeout(timeoutId);
      window.clearInterval(intervalId);
    };
  }, []);

  const nowTopPercent = useMemo(() => {
    const minutes = now.getHours() * 60 + now.getMinutes() + now.getSeconds() / 60;
    if (minutes < 0 || minutes > TOTAL_MINUTES) return null;
    return (minutes / TOTAL_MINUTES) * 100;
  }, [now]);

  const todayLive = dateOnly(now);
  const showNowIndicator = days.some((day) => isSameDay(day, todayLive));

  useEffect(() => {
    function onWindowPointerUp(pointerEvent: PointerEvent) {
      const drag = dragRef.current;
      if (!drag || pointerEvent.pointerId !== drag.pointerId) return;

      const startMinutes = Math.min(drag.originMinutes, drag.currentMinutes);
      let endMinutes =
        Math.max(drag.originMinutes, drag.currentMinutes) + SLOT_MINUTES;
      if (!drag.moved) {
        endMinutes = Math.min(
          startMinutes + DEFAULT_CLICK_DURATION_MINUTES,
          TOTAL_MINUTES,
        );
      }
      if (endMinutes <= startMinutes) {
        endMinutes = Math.min(startMinutes + SLOT_MINUTES, TOTAL_MINUTES);
      }

      const column = columnRefs.current.get(drag.dayKey);
      const anchor = column
        ? buildAnchorFromColumn(column, startMinutes, endMinutes)
        : {
            left: pointerEvent.clientX,
            top: pointerEvent.clientY,
            right: pointerEvent.clientX,
            bottom: pointerEvent.clientY,
          };

      onCreateEvent({
        day: drag.day,
        startTime: minutesToTimeLabel(startMinutes),
        endTime: minutesToTimeLabel(endMinutes),
        anchor,
      });
      clearDrag();
    }

    function onWindowPointerCancel(pointerEvent: PointerEvent) {
      const drag = dragRef.current;
      if (!drag || pointerEvent.pointerId !== drag.pointerId) return;
      clearDrag();
    }

    window.addEventListener("pointerup", onWindowPointerUp);
    window.addEventListener("pointercancel", onWindowPointerCancel);
    return () => {
      window.removeEventListener("pointerup", onWindowPointerUp);
      window.removeEventListener("pointercancel", onWindowPointerCancel);
    };
  }, [clearDrag, onCreateEvent]);

  function updateDragFromClientY(clientY: number) {
    const drag = dragRef.current;
    if (!drag) return;
    const column = columnRefs.current.get(drag.dayKey);
    if (!column) return;
    const rect = column.getBoundingClientRect();
    const currentMinutes = snapPointerToMinutes(clientY, rect.top, rect.height);
    if (currentMinutes !== drag.currentMinutes) {
      drag.currentMinutes = currentMinutes;
      if (currentMinutes !== drag.originMinutes) drag.moved = true;
      const startMinutes = Math.min(drag.originMinutes, currentMinutes);
      const endMinutes =
        Math.max(drag.originMinutes, currentMinutes) + SLOT_MINUTES;
      setSelection({
        dayKey: drag.dayKey,
        startMinutes,
        endMinutes,
      });
    }
  }

  function handleColumnPointerDown(
    day: Date,
    pointerEvent: ReactPointerEvent<HTMLDivElement>,
  ) {
    if (pointerEvent.button !== 0) return;
    const target = pointerEvent.target as HTMLElement;
    if (target.closest(`.${styles.eventBlock}`)) return;

    const dayKey = formatDateId(day);
    const column = columnRefs.current.get(dayKey);
    if (!column) return;
    const rect = column.getBoundingClientRect();
    const originMinutes = snapPointerToMinutes(
      pointerEvent.clientY,
      rect.top,
      rect.height,
    );

    dragRef.current = {
      day,
      dayKey,
      originMinutes,
      currentMinutes: originMinutes,
      pointerId: pointerEvent.pointerId,
      moved: false,
    };
    setSelection({
      dayKey,
      startMinutes: originMinutes,
      endMinutes: originMinutes + SLOT_MINUTES,
    });
    column.setPointerCapture(pointerEvent.pointerId);
    pointerEvent.preventDefault();
  }

  function handleColumnPointerMove(
    pointerEvent: ReactPointerEvent<HTMLDivElement>,
  ) {
    if (!dragRef.current) return;
    updateDragFromClientY(pointerEvent.clientY);
  }

  const pendingDayKey = pendingCreate ? formatDateId(pendingCreate.day) : null;
  const pendingSelection =
    pendingCreate && pendingDayKey
      ? {
          dayKey: pendingDayKey,
          startMinutes: timeLabelToMinutesFromStart(pendingCreate.startTime),
          endMinutes: timeLabelToMinutesFromStart(pendingCreate.endTime),
        }
      : null;

  return (
    <div
      className={styles.timeGrid}
      data-single={singleDay ? "true" : "false"}
      data-selecting={selection || pendingSelection ? "true" : "false"}
      style={{ ["--day-count" as string]: String(days.length) }}
    >
      <FadeScrollArea
        className={styles.timeGridScrollWrap}
        viewportClassName={styles.timeGridScroll}
        scrollRef={scrollRef}
      >
          <div className={styles.timeGridHeader}>
            <div className={styles.timeGutterSpacer} aria-hidden="true" />
            {days.map((day) => {
              const isToday = isSameDay(day, today);
              const weekday = WEEKDAY_SHORT_FORMAT.format(day);
              const dayLabel = new Intl.DateTimeFormat("fr-FR", {
                weekday: "long",
                day: "numeric",
                month: "long",
              }).format(day);
              return (
                <button
                  key={formatDateId(day)}
                  type="button"
                  className={styles.dayHeader}
                  data-today={isToday ? "true" : "false"}
                  aria-label={
                    isToday ? `${dayLabel}, aujourd’hui` : dayLabel
                  }
                  aria-current={isToday ? "date" : undefined}
                  onClick={() => onSelectDay(day)}
                >
                  <span className={styles.dayHeaderWeekday} aria-hidden>
                    {weekday}
                  </span>
                  <span className={styles.dayHeaderNumber} aria-hidden>
                    {day.getDate()}
                  </span>
                </button>
              );
            })}
          </div>

        <div className={styles.timeGridBody}>
          <div className={styles.hourLabels}>
            {HOURS.map((hour) => (
              <div key={hour} className={styles.hourLabel}>
                {`${String(hour).padStart(2, "0")}:00`}
              </div>
            ))}
          </div>

          <div className={styles.dayColumns}>
            {days.map((day) => {
              const dayKey = formatDateId(day);
              const dayBlocks = blocksForDay(eventBlocks, day);
              const daySelection =
                selection?.dayKey === dayKey
                  ? selection
                  : pendingSelection?.dayKey === dayKey
                    ? pendingSelection
                    : null;

              return (
                <div
                  key={dayKey}
                  ref={(element) => {
                    if (element) columnRefs.current.set(dayKey, element);
                    else columnRefs.current.delete(dayKey);
                  }}
                  className={styles.dayColumn}
                  data-today={isSameDay(day, today) ? "true" : "false"}
                  onPointerDown={(pointerEvent) =>
                    handleColumnPointerDown(day, pointerEvent)
                  }
                  onPointerMove={handleColumnPointerMove}
                >
                  {HOURS.map((hour) => (
                    <div key={hour} className={styles.hourSlot} />
                  ))}

                  {showNowIndicator &&
                  isSameDay(day, todayLive) &&
                  nowTopPercent !== null ? (
                    <div
                      className={styles.nowIndicator}
                      style={{ top: `${nowTopPercent}%` }}
                      aria-hidden="true"
                    >
                      <span className={styles.nowDot} />
                      <span className={styles.nowLine} />
                    </div>
                  ) : null}

                  {daySelection ? (
                    <div
                      className={styles.selectionGhost}
                      style={{
                        top: `${(daySelection.startMinutes / TOTAL_MINUTES) * 100}%`,
                        height: `${((daySelection.endMinutes - daySelection.startMinutes) / TOTAL_MINUTES) * 100}%`,
                      }}
                    >
                      <span className={styles.selectionGhostLabel}>
                        {minutesToTimeLabel(daySelection.startMinutes)}
                        {" – "}
                        {minutesToTimeLabel(daySelection.endMinutes)}
                      </span>
                    </div>
                  ) : null}

                  <DayColumnEvents
                    eventBlocks={dayBlocks}
                    viewerMemberIds={viewerMemberIds}
                    singleDay={singleDay}
                    onSelectEvent={onSelectEvent}
                  />
                </div>
              );
            })}
          </div>
        </div>
      </FadeScrollArea>
    </div>
  );
}
