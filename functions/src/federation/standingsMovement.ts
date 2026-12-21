import type { PoolStandingRow } from "./federationTypes";

/**
 * Ligne de classement enrichie de sa référence de la semaine (flèches de rang
 * et « +n » de points).
 */
export type PoolStandingRowWithMovement = PoolStandingRow & {
  /** Rang avant les changements de la semaine en cours, `null` si inconnu. */
  previousRank: number | null;
  /** Points avant les changements de la semaine en cours, `null` si inconnus. */
  previousPoints: number | null;
};

/**
 * Lundi (`YYYYMMDD`) de la semaine de [dateId] (`YYYYMMDD`) : identifiant de
 * semaine des flèches de classement.
 */
export function weekIdOf(dateId: string): string {
  const year = Number(dateId.slice(0, 4));
  const month = Number(dateId.slice(4, 6));
  const day = Number(dateId.slice(6, 8));
  const date = new Date(Date.UTC(year, month - 1, day));
  const sinceMonday = (date.getUTCDay() + 6) % 7;
  date.setUTCDate(date.getUTCDate() - sinceMonday);
  const pad = (value: number) => String(value).padStart(2, "0");
  return `${date.getUTCFullYear()}${pad(date.getUTCMonth() + 1)}${pad(date.getUTCDate())}`;
}

function numberOrNull(value: unknown): number | null {
  return typeof value === "number" && Number.isFinite(value) ? value : null;
}

/**
 * Pose `previousRank` et `previousPoints` sur chaque ligne du nouveau
 * classement. La référence est figée au premier changement de classement
 * d'une nouvelle semaine (= classement de fin de la semaine précédente) ; les
 * changements suivants de la même semaine (plusieurs matchs le week-end) la
 * gardent, et les flèches restent affichées jusqu'aux matchs de la semaine
 * suivante. [previousRows] : lignes brutes du document `standings`
 * précédent ; [previousWeekId] : semaine où cette référence a été figée.
 * Retourne aussi `frozen` : vrai si la référence vient d'être figée (la date
 * du gel est alors à réécrire).
 */
export function applyRankMovement(params: {
  previousRows: unknown[];
  previousWeekId: string | null;
  nextRows: PoolStandingRow[];
  weekId: string;
}): {
  rows: PoolStandingRowWithMovement[];
  rankWeekId: string | null;
  frozen: boolean;
} {
  const previousByKey = new Map<string, Record<string, unknown>>();
  for (const raw of params.previousRows) {
    if (!raw || typeof raw !== "object") continue;
    const row = raw as Record<string, unknown>;
    if (typeof row.key === "string") previousByKey.set(row.key, row);
  }
  if (previousByKey.size === 0) {
    return {
      rows: params.nextRows.map((row) => ({
        ...row,
        previousRank: null,
        previousPoints: null,
      })),
      rankWeekId: null,
      frozen: false,
    };
  }
  const changed =
    previousByKey.size !== params.nextRows.length ||
    params.nextRows.some((row) => {
      const before = previousByKey.get(row.key);
      return (
        !before ||
        before.rank !== row.rank ||
        before.points !== row.points ||
        before.played !== row.played
      );
    });
  const freeze = changed && params.previousWeekId !== params.weekId;
  return {
    rows: params.nextRows.map((row) => {
      const before = previousByKey.get(row.key);
      if (!before) return { ...row, previousRank: null, previousPoints: null };
      if (freeze) {
        const rank = numberOrNull(before.rank);
        return {
          ...row,
          previousRank: rank != null && rank > 0 ? rank : null,
          previousPoints: numberOrNull(before.points),
        };
      }
      return {
        ...row,
        previousRank: numberOrNull(before.previousRank),
        previousPoints: numberOrNull(before.previousPoints),
      };
    }),
    rankWeekId: freeze ? params.weekId : params.previousWeekId,
    frozen: freeze,
  };
}
