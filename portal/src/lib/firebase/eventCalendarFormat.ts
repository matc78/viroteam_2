import { dateOnly } from "./eventTypes";

/** Début de semaine (lundi). */
export function startOfWeek(date: Date): Date {
  const day = dateOnly(date);
  const weekday = day.getDay();
  const offset = weekday === 0 ? -6 : 1 - weekday;
  day.setDate(day.getDate() + offset);
  return day;
}

/** Fin de semaine (dimanche). */
export function endOfWeek(date: Date): Date {
  const start = startOfWeek(date);
  const end = new Date(start);
  end.setDate(start.getDate() + 6);
  return end;
}

/** Grille mois (6 semaines × 7 jours, lundi → dimanche). */
export function buildMonthGrid(monthCursor: Date): Date[] {
  const firstOfMonth = new Date(
    monthCursor.getFullYear(),
    monthCursor.getMonth(),
    1,
  );
  const gridStart = startOfWeek(firstOfMonth);
  const days: Date[] = [];
  for (let index = 0; index < 42; index += 1) {
    const day = new Date(gridStart);
    day.setDate(gridStart.getDate() + index);
    days.push(day);
  }
  return days;
}

/** Jours d'une semaine à partir d'une date. */
export function buildWeekDays(weekCursor: Date): Date[] {
  const start = startOfWeek(weekCursor);
  return Array.from({ length: 7 }, (_, index) => {
    const day = new Date(start);
    day.setDate(start.getDate() + index);
    return day;
  });
}

/**
 * Libellé période calendrier selon la vue : « Novembre 2026 »,
 * « Lundi 2 novembre 2026 », « 2 – 8 nov. 2026 », « 26 oct. – 1 nov. 2026 ».
 */
export function formatCalendarPeriodLabel(
  cursor: Date,
  view: "month" | "week" | "day",
): string {
  if (view === "month") {
    return capitalizeFirst(
      new Intl.DateTimeFormat("fr-FR", {
        month: "long",
        year: "numeric",
      }).format(cursor),
    );
  }
  if (view === "day") {
    return capitalizeFirst(
      new Intl.DateTimeFormat("fr-FR", {
        weekday: "long",
        day: "numeric",
        month: "long",
        year: "numeric",
      }).format(cursor),
    );
  }
  const start = startOfWeek(cursor);
  const end = endOfWeek(cursor);
  const endLabel = new Intl.DateTimeFormat("fr-FR", {
    day: "numeric",
    month: "short",
    year: "numeric",
  }).format(end);
  if (start.getMonth() === end.getMonth()) {
    return `${start.getDate()} – ${endLabel}`;
  }
  const startLabel = new Intl.DateTimeFormat("fr-FR", {
    day: "numeric",
    month: "short",
    ...(start.getFullYear() !== end.getFullYear() ? { year: "numeric" } : {}),
  }).format(start);
  return `${startLabel} – ${endLabel}`;
}

/** Met la première lettre en capitale (libellés `Intl` en minuscules). */
function capitalizeFirst(label: string): string {
  return label.charAt(0).toUpperCase() + label.slice(1);
}

/** Formate l'heure d'un event (fr-FR). */
export function formatEventTime(iso: string): string {
  return new Intl.DateTimeFormat("fr-FR", {
    hour: "2-digit",
    minute: "2-digit",
  }).format(new Date(iso));
}

/** Formate date + heure courte pour listes. */
export function formatEventWhen(iso: string): string {
  return new Intl.DateTimeFormat("fr-FR", {
    weekday: "short",
    day: "numeric",
    month: "short",
    hour: "2-digit",
    minute: "2-digit",
  }).format(new Date(iso));
}

/** Formate un en-tête de jour. */
export function formatDayHeading(date: Date): string {
  return new Intl.DateTimeFormat("fr-FR", {
    weekday: "long",
    day: "numeric",
    month: "long",
  }).format(date);
}
