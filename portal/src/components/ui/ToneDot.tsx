import type { CSSProperties } from "react";
import type { TeamCategoryPaletteTone } from "@/lib/teams/teamCategoryTone";
import styles from "./ToneDot.module.css";

/**
 * Point de couleur d'une catégorie d'équipe (`--tone-*`), même taille partout.
 * Sans `tone`, reprend la variable `--tone` posée par le parent.
 */
export function ToneDot({
  tone,
  className,
}: {
  tone?: TeamCategoryPaletteTone | null;
  className?: string;
}) {
  const style = tone
    ? ({ "--dot-color": `var(--tone-${tone})` } as CSSProperties)
    : undefined;
  return (
    <span
      className={[styles.dot, className].filter(Boolean).join(" ")}
      style={style}
      aria-hidden
    />
  );
}
