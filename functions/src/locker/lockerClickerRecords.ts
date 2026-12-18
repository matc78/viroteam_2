import { LockerPerson } from "./lockerTypes";

/** Record de saison d'un membre (`clubs/{clubId}/lockerClicker/{memberId}`). */
export interface ClickerSeasonRecord {
  best: number;
  at: Date;
  seasonKey: string;
}

/** Entrée de `lockerStats/{teamId}/clicker/records.entries`. */
export interface ClickerRecordEntry {
  best: number;
  at: Date;
  name: string;
  photoUrl: string | null;
}

/**
 * Records du clicker d'une équipe, recalculés depuis les records perso :
 * un joueur de `playerIds` avec un record de la saison `seasonKey` (meilleur
 * score > 0) y figure, même s'il est arrivé dans l'équipe après son record ;
 * un membre qui n'y joue plus, ou dont le record est d'une autre saison, n'y
 * figure pas. Nom et photo viennent de `people`.
 */
export function buildClickerRecords(
  records: Record<string, ClickerSeasonRecord>,
  playerIds: string[],
  seasonKey: string,
  people: Record<string, LockerPerson>
): { entries: Record<string, ClickerRecordEntry> } {
  const entries: Record<string, ClickerRecordEntry> = {};
  for (const id of new Set(playerIds)) {
    const record = records[id];
    if (!record || record.seasonKey !== seasonKey) continue;
    if (!Number.isFinite(record.best) || record.best <= 0) continue;
    entries[id] = {
      best: record.best,
      at: record.at,
      name: people[id]?.name ?? "",
      photoUrl: people[id]?.photoUrl ?? null,
    };
  }
  return { entries };
}

/** Lit un document `lockerClicker/{memberId}` ; `null` sans record exploitable. */
export function parseClickerSeasonRecord(data: Record<string, unknown>): ClickerSeasonRecord | null {
  const best = data.best;
  const bestAt = data.bestAt as { toDate?: () => Date } | undefined;
  const seasonKey = data.seasonKey;
  if (typeof best !== "number" || typeof seasonKey !== "string") return null;
  if (!bestAt || typeof bestAt.toDate !== "function") return null;
  return { best, at: bestAt.toDate(), seasonKey };
}
