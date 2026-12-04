import { rankMedal } from "@/lib/standings/standingsGroups";
import styles from "./RankBadge.module.css";

/** Props de la pastille de rang. */
type RankBadgeProps = {
  /** Rang (1 = premier) ; `null` → « – » (pas encore classée). */
  rank: number | null;
  /** sm : puces · md : tableau · lg : en-tête de saison. */
  size?: "sm" | "md" | "lg";
  className?: string;
};

/**
 * Seule pastille de rang du portail : médaille (`--medal-*`) sur le podium
 * et en 4e, neutre ensuite.
 */
export function RankBadge({ rank, size = "md", className }: RankBadgeProps) {
  const medal = rank ? rankMedal(rank) : null;
  return (
    <span
      className={[styles.rank, className].filter(Boolean).join(" ")}
      data-size={size}
      data-medal={medal ?? undefined}
      aria-label={rank ? `${rank}e` : undefined}
    >
      {rank ?? "–"}
    </span>
  );
}
