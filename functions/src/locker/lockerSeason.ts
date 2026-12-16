const PARIS_DATE = new Intl.DateTimeFormat("en-CA", {
  timeZone: "Europe/Paris",
  year: "numeric",
  month: "2-digit",
  day: "2-digit",
});

/** Date calendaire Europe/Paris d'un instant, au format `yyyy-mm-dd`. */
export function parisIsoDate(date: Date): string {
  const parts = PARIS_DATE.formatToParts(date);
  const get = (type: Intl.DateTimeFormatPartTypes): string =>
    parts.find((part) => part.type === type)?.value ?? "00";
  return `${get("year")}-${get("month")}-${get("day")}`;
}

/** Identifiant de jour d'usage (`users/{uid}/usageDays/{yyyymmdd}`, jour Europe/Paris). */
export function parisDayId(date: Date): string {
  return parisIsoDate(date).replace(/-/g, "");
}

/**
 * Clé de saison du clicker : date calendaire Europe/Paris de
 * `clubs/{clubId}.seasonEndDate` (`yyyy-mm-dd`), ou `"none"` sans fin de
 * saison. Un record d'une autre clé n'appartient pas à la saison en cours.
 */
export function seasonKeyOf(seasonEndDate: Date | null): string {
  if (seasonEndDate === null || Number.isNaN(seasonEndDate.getTime())) return "none";
  return parisIsoDate(seasonEndDate);
}
