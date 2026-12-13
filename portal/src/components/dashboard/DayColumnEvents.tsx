"use client";

import { useEffect, useMemo, useRef, useState } from "react";
import type { ClubEventView } from "@/lib/firebase/eventService";
import { formatEventTime } from "@/lib/firebase/eventService";
import type { CalendarEventBlock } from "@/lib/planning/calendarEventBlocks";
import type { PopoverAnchorRect } from "@/lib/planning/anchoredPopoverPosition";
import { rectFromElement } from "@/lib/planning/anchoredPopoverPosition";
import {
  overlappingClusterIds,
  packOverlappingEvents,
} from "@/lib/planning/eventOverlapLayout";
import {
  resolveViewerEventFill,
  viewerEventFillAttr,
} from "@/lib/planning/viewerEventFill";
import {
  TOTAL_MINUTES,
  blockColorStyle,
  eventBlockLabels,
  minutesFromIso,
} from "./planningCalendarUtils";
import styles from "./PlanningCalendar.module.css";

type DayColumnEventsProps = {
  eventBlocks: CalendarEventBlock[];
  viewerMemberIds: string[];
  singleDay: boolean;
  onSelectEvent: (
    event: ClubEventView,
    anchor: PopoverAnchorRect,
    color: string,
  ) => void;
};

/** Blocs horaires d'une journée, packés en cascade chevauchée (style Google). */
export function DayColumnEvents({
  eventBlocks,
  viewerMemberIds,
  singleDay,
  onSelectEvent,
}: DayColumnEventsProps) {
  const [hoveredBlockId, setHoveredBlockId] = useState<string | null>(null);
  const hoverClearFrameRef = useRef<number | null>(null);

  useEffect(() => {
    return () => {
      if (hoverClearFrameRef.current !== null) {
        cancelAnimationFrame(hoverClearFrameRef.current);
      }
    };
  }, []);

  const packed = useMemo(
    () =>
      packOverlappingEvents(
        eventBlocks.map((block) => {
          const startMinutes = Math.max(
            0,
            Math.min(TOTAL_MINUTES - 15, minutesFromIso(block.event.startsAt)),
          );
          const rawEnd = minutesFromIso(block.event.endsAt);
          const endMinutes = Math.max(
            startMinutes + 30,
            Math.min(TOTAL_MINUTES, rawEnd),
          );
          return {
            id: block.blockId,
            startMinutes,
            endMinutes,
          };
        }),
      ),
    [eventBlocks],
  );

  const layoutById = useMemo(
    () => new Map(packed.map((item) => [item.id, item])),
    [packed],
  );

  const hoverClusterIds = useMemo(() => {
    if (!hoveredBlockId) return null;
    return overlappingClusterIds(hoveredBlockId, packed);
  }, [hoveredBlockId, packed]);

  const hoverLayout = useMemo(() => {
    if (!hoveredBlockId || !hoverClusterIds) return null;
    const hovered = layoutById.get(hoveredBlockId);
    if (!hovered) return null;

    const leftPeekIds = packed
      .filter(
        (item) =>
          hoverClusterIds.has(item.id) && item.column < hovered.column,
      )
      .sort((a, b) => a.column - b.column)
      .map((item) => item.id);

    const rightPeekIds = packed
      .filter(
        (item) =>
          hoverClusterIds.has(item.id) && item.column > hovered.column,
      )
      .sort((a, b) => a.column - b.column)
      .map((item) => item.id);

    return { leftPeekIds, rightPeekIds };
  }, [hoveredBlockId, hoverClusterIds, layoutById, packed]);

  return (
    <>
      {eventBlocks.map((block) => {
        const layout = layoutById.get(block.blockId);
        if (!layout) return null;
        const event = block.event;
        const top = (layout.startMinutes / TOTAL_MINUTES) * 100;
        const durationMinutes = layout.endMinutes - layout.startMinutes;
        const height = (durationMinutes / TOTAL_MINUTES) * 100;
        const isStacked = layout.columnCount > 1;
        const isInHoverCluster =
          hoverClusterIds?.has(block.blockId) === true && isStacked;
        const stackSize =
          isInHoverCluster && hoverLayout
            ? 1 + hoverLayout.leftPeekIds.length + hoverLayout.rightPeekIds.length
            : layout.columnCount;
        const peekPercent =
          stackSize <= 1 ? 0 : Math.min(18, 90 / stackSize);

        let leftPercent = layout.column * peekPercent;
        let widthPercent = 100 - leftPercent;
        let isFrontmost = layout.column === layout.columnCount - 1;
        let zIndex = 2 + layout.column;
        let peekSide: "left" | "right" | null = null;
        // Réserve visuelle sous les bandeaux droits (le hit-test garde la largeur pleine).
        let textInsetRightPercent = 0;

        if (isInHoverCluster && hoverLayout) {
          const { leftPeekIds, rightPeekIds } = hoverLayout;

          if (block.blockId === hoveredBlockId) {
            leftPercent = leftPeekIds.length * peekPercent;
            // S'étend sous les bandeaux droits pour éviter un trou de hit-test.
            widthPercent = 100 - leftPercent;
            const rightPeekCoverPercent = rightPeekIds.length * peekPercent;
            // padding-% est relatif à la largeur du bloc : convertir depuis la colonne.
            textInsetRightPercent =
              widthPercent > 0
                ? (rightPeekCoverPercent / widthPercent) * 100
                : 0;
            isFrontmost = true;
            zIndex = 40;
          } else {
            const leftPeekIndex = leftPeekIds.indexOf(block.blockId);
            if (leftPeekIndex >= 0) {
              const stripsFromLeft = leftPeekIds.length - leftPeekIndex;
              leftPercent = leftPeekIndex * peekPercent;
              widthPercent = stripsFromLeft * peekPercent;
              isFrontmost = false;
              zIndex = 2 + leftPeekIndex;
              peekSide = "left";
            } else {
              const rightPeekIndex = rightPeekIds.indexOf(block.blockId);
              if (rightPeekIndex >= 0) {
                const stripsFromRight = rightPeekIds.length - rightPeekIndex;
                leftPercent = 100 - stripsFromRight * peekPercent;
                // Cascade vers la droite : les bandeaux plus à gauche restent
                // atteignables, sans trou entre le survolé et ses voisins.
                widthPercent = stripsFromRight * peekPercent;
                isFrontmost = false;
                zIndex = 50 + rightPeekIndex;
                peekSide = "right";
              }
              // Même colonne que le survolé : conserve le layout packing.
            }
          }
        }

        const { typeLabel, detailLabel } = eventBlockLabels(event);
        const startLabel = formatEventTime(event.startsAt);
        const endLabel = formatEventTime(event.endsAt);
        const isCompact = durationMinutes < 45;
        const showTimeRange = durationMinutes >= 45;
        const showMeta = singleDay && durationMinutes >= 75;
        const useFlushStack = isStacked;
        const rsvpFill = viewerEventFillAttr(
          resolveViewerEventFill({
            teamMemberIds: event.teamMemberIds,
            rsvpByMemberId: event.rsvpByMemberId,
            viewerMemberIds,
          }),
        );

        return (
          <button
            key={block.blockId}
            type="button"
            className={styles.eventBlock}
            data-planning-event-block="true"
            data-event-id={event.id}
            data-colored="true"
            data-rsvp-fill={rsvpFill}
            data-compact={isCompact ? "true" : "false"}
            data-stacked={isStacked ? "true" : "false"}
            data-frontmost={isFrontmost ? "true" : "false"}
            data-peek-side={peekSide ?? undefined}
            style={{
              ...blockColorStyle(block),
              top: `${top}%`,
              height: `${Math.max(height, 2.2)}%`,
              left: useFlushStack
                ? `${leftPercent}%`
                : `calc(${leftPercent}% + 0.12rem)`,
              width: useFlushStack
                ? `${widthPercent}%`
                : `calc(${widthPercent}% - 0.24rem)`,
              zIndex,
              ...(textInsetRightPercent > 0
                ? {
                    // Laisse un peu d'air avant le bandeau voisin.
                    paddingRight: `calc(${textInsetRightPercent}% + 0.35rem)`,
                  }
                : null),
            }}
            onClick={(mouseEvent) =>
              onSelectEvent(
                event,
                rectFromElement(mouseEvent.currentTarget),
                block.color,
              )
            }
            onPointerDown={(pointerEvent) => pointerEvent.stopPropagation()}
            onPointerEnter={() => {
              if (hoverClearFrameRef.current !== null) {
                cancelAnimationFrame(hoverClearFrameRef.current);
                hoverClearFrameRef.current = null;
              }
              if (isStacked) setHoveredBlockId(block.blockId);
            }}
            onPointerLeave={(pointerEvent) => {
              const nextTarget = pointerEvent.relatedTarget;
              if (
                nextTarget instanceof Element &&
                nextTarget.closest("[data-planning-event-block]")
              ) {
                return;
              }
              // Laisse le temps à un bandeau voisin de prendre le survol
              // (évite le reset vers le bloc front le plus à droite).
              const leavingId = block.blockId;
              if (hoverClearFrameRef.current !== null) {
                cancelAnimationFrame(hoverClearFrameRef.current);
              }
              hoverClearFrameRef.current = requestAnimationFrame(() => {
                hoverClearFrameRef.current = null;
                setHoveredBlockId((current) =>
                  current === leavingId ? null : current,
                );
              });
            }}
          >
            {isCompact ? (
              <span className={styles.eventBlockTitle}>
                {typeLabel}
                {detailLabel ? ` · ${detailLabel}` : ""}, {startLabel}
              </span>
            ) : (
              <>
                <span className={styles.eventBlockTitle}>{typeLabel}</span>
                {detailLabel ? (
                  <span className={styles.eventBlockDetail}>{detailLabel}</span>
                ) : null}
                {showTimeRange ? (
                  <span className={styles.eventBlockTime}>
                    {startLabel} – {endLabel}
                  </span>
                ) : null}
                {showMeta ? (
                  <span className={styles.eventBlockMeta}>
                    {event.location ? event.location : null}
                  </span>
                ) : null}
              </>
            )}
          </button>
        );
      })}
    </>
  );
}
