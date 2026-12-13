import type { CSSProperties } from "react";
import type { ClubEventView } from "@/lib/firebase/eventService";
import {
  dateOnly,
  eventTypeLabel,
  formatDateId,
} from "@/lib/firebase/eventService";
import type { CalendarEventBlock } from "@/lib/planning/calendarEventBlocks";
import type {
  CalendarView,
  CreateEventDraft,
} from "./PlanningCalendar";

/** Jour court (« lun. »), partagé par les en-têtes mois et semaine. */
export const WEEKDAY_SHORT_FORMAT = new Intl.DateTimeFormat("fr-FR", {
  weekday: "short",
});
export const HOUR_START = 0;
export const HOUR_END = 24;
export const HOURS = Array.from(
  { length: HOUR_END - HOUR_START },
  (_, index) => HOUR_START + index,
);
export const SLOT_MINUTES = 15;
export const TOTAL_MINUTES = (HOUR_END - HOUR_START) * 60;
export const DEFAULT_CLICK_DURATION_MINUTES = 60;
export const DEFAULT_MONTH_START = "18:00";
export const DEFAULT_MONTH_END = "19:30";
/** Hauteur d'une heure (alignée sur `.hourLabels` / `.dayColumns` CSS). */
export const HOUR_ROW_REM = 3.2;

/** Minutes depuis minuit pour un ISO datetime. */
export function minutesFromIso(iso: string): number {
  const date = new Date(iso);
  return date.getHours() * 60 + date.getMinutes();
}

/** Style couleur d'un bloc agenda (label ou fallback). */
export function blockColorStyle(block: CalendarEventBlock): CSSProperties {
  return {
    "--event-color": block.color,
  } as CSSProperties;
}

export function isSameDay(a: Date, b: Date): boolean {
  return formatDateId(a) === formatDateId(b);
}

export function blocksForDay(
  blocks: CalendarEventBlock[],
  day: Date,
): CalendarEventBlock[] {
  return blocks.filter((block) =>
    isSameDay(dateOnly(new Date(block.event.startsAt)), day),
  );
}

export function shiftCursor(
  cursor: Date,
  view: CalendarView,
  direction: -1 | 1,
): Date {
  const next = new Date(cursor);
  if (view === "month") {
    next.setMonth(next.getMonth() + direction);
    return dateOnly(new Date(next.getFullYear(), next.getMonth(), 1));
  }
  if (view === "week") {
    next.setDate(next.getDate() + direction * 7);
    return dateOnly(next);
  }
  next.setDate(next.getDate() + direction);
  return dateOnly(next);
}

/** Convertit des minutes depuis HOUR_START en `HH:mm`. */
export function minutesToTimeLabel(minutesFromStart: number): string {
  const totalMinutes = HOUR_START * 60 + minutesFromStart;
  const hours = Math.floor(totalMinutes / 60);
  const minutes = totalMinutes % 60;
  return `${String(hours).padStart(2, "0")}:${String(minutes).padStart(2, "0")}`;
}

/** Convertit `HH:mm` en minutes depuis HOUR_START. */
export function timeLabelToMinutesFromStart(label: string): number {
  const match = /^(\d{1,2}):(\d{2})$/.exec(label);
  if (!match) return 0;
  const total = Number(match[1]) * 60 + Number(match[2]);
  return Math.min(
    TOTAL_MINUTES,
    Math.max(0, total - HOUR_START * 60),
  );
}

/** Snappe une position Y de colonne vers un créneau de 15 minutes. */
export function snapPointerToMinutes(
  clientY: number,
  columnTop: number,
  columnHeight: number,
): number {
  if (columnHeight <= 0) return 0;
  const ratio = Math.min(1, Math.max(0, (clientY - columnTop) / columnHeight));
  const rawMinutes = ratio * TOTAL_MINUTES;
  const snapped =
    Math.floor(rawMinutes / SLOT_MINUTES) * SLOT_MINUTES;
  return Math.min(TOTAL_MINUTES - SLOT_MINUTES, Math.max(0, snapped));
}

export function buildAnchorFromColumn(
  column: HTMLElement,
  startMinutes: number,
  endMinutes: number,
): CreateEventDraft["anchor"] {
  const rect = column.getBoundingClientRect();
  const top = rect.top + (startMinutes / TOTAL_MINUTES) * rect.height;
  const bottom = rect.top + (endMinutes / TOTAL_MINUTES) * rect.height;
  return {
    left: rect.left,
    top,
    right: rect.right,
    bottom: Math.max(bottom, top + 8),
  };
}

/** Lignes d'un bloc agenda : type, puis équipe / catégorie. */
export type EventBlockLabels = {
  typeLabel: string;
  detailLabel: string | null;
};

/**
 * Extrait le suffixe d'un titre « Type - détail » (ex. « Entraînement - Senior 1 »).
 */
function detailFromEventTitle(title: string, typeLabel: string): string | null {
  const trimmed = title.trim();
  if (!trimmed || trimmed === typeLabel) return null;
  const prefix = `${typeLabel} - `;
  if (trimmed.startsWith(prefix)) {
    const rest = trimmed.slice(prefix.length).trim();
    return rest || null;
  }
  return trimmed;
}

/** Type + détail (équipe / catégorie) pour un bloc agenda. */
export function eventBlockLabels(event: ClubEventView): EventBlockLabels {
  if (event.type === "other") {
    const title = event.title.trim();
    const teamLabel =
      event.teamLabels.find((label) => label && label !== "Club") ?? null;
    return {
      typeLabel: title || eventTypeLabel(event.type),
      detailLabel: teamLabel,
    };
  }
  const typeLabel = eventTypeLabel(event.type);
  const teamLabel =
    event.teamLabels.find((label) => label && label !== "Club") ??
    detailFromEventTitle(event.title, typeLabel);
  return { typeLabel, detailLabel: teamLabel };
}

/** Libellé compact (mois / tooltip), ex. « Entraînement - M18 ». */
export function formatEventBlockTitle(event: ClubEventView): string {
  const { typeLabel, detailLabel } = eventBlockLabels(event);
  if (detailLabel) return `${typeLabel} - ${detailLabel}`;
  return typeLabel;
}
