import type { EventType } from "@/lib/firebase/eventService";

const TIME_HOUR_START = 0;
const TIME_HOUR_END = 24;

export const EVENT_TYPES: EventType[] = [
  "training",
  "match",
  "tournament",
  "meeting",
  "other",
];

export const TYPE_TONE: Record<EventType, string> = {
  training: "blue",
  match: "green",
  tournament: "amber",
  meeting: "cyan",
  other: "neutral",
};

/** Construit la liste des créneaux de 15 minutes. */
export function buildQuarterHourOptions(includeEndHour = false): string[] {
  const options: string[] = [];
  for (let hour = TIME_HOUR_START; hour <= TIME_HOUR_END; hour += 1) {
    for (const minute of [0, 15, 30, 45]) {
      if (hour === TIME_HOUR_END && minute > 0) break;
      if (!includeEndHour && hour === TIME_HOUR_END) break;
      options.push(
        `${String(hour).padStart(2, "0")}:${String(minute).padStart(2, "0")}`,
      );
    }
  }
  if (includeEndHour) {
    options.push(`${String(TIME_HOUR_END).padStart(2, "0")}:00`);
  }
  return Array.from(new Set(options));
}

export const START_TIME_OPTIONS = buildQuarterHourOptions(false);
export const END_TIME_OPTIONS = buildQuarterHourOptions(true);

export function snapToQuarterHour(value: string, options: string[]): string {
  if (options.includes(value)) return value;
  const match = /^(\d{1,2}):(\d{2})$/.exec(value);
  if (!match) return options[0] ?? "18:00";
  const total = Number(match[1]) * 60 + Number(match[2]);
  const snapped = Math.round(total / 15) * 15;
  const hours = Math.floor(snapped / 60);
  const minutes = snapped % 60;
  const label = `${String(hours).padStart(2, "0")}:${String(minutes).padStart(2, "0")}`;
  return options.includes(label) ? label : (options[0] ?? "18:00");
}

export function shiftTimeLabel(value: string, deltaMinutes: number): string {
  const match = /^(\d{1,2}):(\d{2})$/.exec(value);
  if (!match) return value;
  const total = Number(match[1]) * 60 + Number(match[2]) + deltaMinutes;
  const clamped = Math.min(
    TIME_HOUR_END * 60,
    Math.max(TIME_HOUR_START * 60, total),
  );
  const hours = Math.floor(clamped / 60);
  const minutes = clamped % 60;
  return `${String(hours).padStart(2, "0")}:${String(minutes).padStart(2, "0")}`;
}

/** Formate une date pour un input `type="date"`. */
export function toDateInputValue(date: Date): string {
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, "0");
  const dayOfMonth = String(date.getDate()).padStart(2, "0");
  return `${year}-${month}-${dayOfMonth}`;
}

/** Parse une valeur `YYYY-MM-DD` en date locale. */
export function parseDateInputValue(value: string): Date | null {
  const match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(value);
  if (!match) return null;
  const year = Number(match[1]);
  const month = Number(match[2]) - 1;
  const dayOfMonth = Number(match[3]);
  const parsed = new Date(year, month, dayOfMonth);
  if (
    parsed.getFullYear() !== year ||
    parsed.getMonth() !== month ||
    parsed.getDate() !== dayOfMonth
  ) {
    return null;
  }
  return parsed;
}
