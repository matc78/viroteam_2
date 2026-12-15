import type { CSSProperties } from "react";
import type { LineupPosition } from "@/lib/lineup/lineupFormations";
import { LINEUP_VOLLEY_COURT_BOUNDS } from "./LineupPitchSvg";

/** Zones du demi-terrain de volley dans l'ordre d'affichage (4-3-2 devant, 5-6-1 derrière). */
export const VOLLEY_ZONE_DISPLAY_ORDER = [4, 3, 2, 5, 6, 1] as const;

/** Pourcentage CSS d'une fraction 0..1. */
export function lineupPercent(fraction: number): string {
  return `${fraction * 100}%`;
}

/** Style d'une case de volley (`index` 0..5 dans `VOLLEY_ZONE_DISPLAY_ORDER`) sur le calque du terrain. */
export function lineupVolleyCellStyle(index: number): CSSProperties {
  const bounds = LINEUP_VOLLEY_COURT_BOUNDS;
  const cellWidth = bounds.width / 3;
  const cellHeight = bounds.height / 2;
  return {
    left: lineupPercent(bounds.left + (index % 3) * cellWidth),
    top: lineupPercent(bounds.top + Math.floor(index / 3) * cellHeight),
    width: lineupPercent(cellWidth),
    height: lineupPercent(cellHeight),
  };
}

/** Style d'un poste de formation (centre de la case) sur le calque du terrain. */
export function lineupPositionStyle(position: LineupPosition): CSSProperties {
  return { left: lineupPercent(position.x), top: lineupPercent(position.y) };
}
