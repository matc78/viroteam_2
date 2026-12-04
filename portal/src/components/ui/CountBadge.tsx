import styles from "./CountBadge.module.css";

/** Props du compteur. */
type CountBadgeProps = {
  count: number;
  /** `danger` : réservé à une action en retard ; sinon accent (non-lus…). */
  tone?: "accent" | "danger";
  className?: string;
  /** Libellé accessible ; sans lui le compteur est masqué aux lecteurs d’écran. */
  label?: string;
};

/**
 * Compteur pastille (non-lus, éléments en attente) : une taille, plafond « 99+ ».
 * Ne rend rien quand `count` vaut 0.
 */
export function CountBadge({
  count,
  tone = "accent",
  className,
  label,
}: CountBadgeProps) {
  if (count <= 0) return null;
  return (
    <span
      className={[styles.badge, className].filter(Boolean).join(" ")}
      data-tone={tone}
      aria-label={label}
      aria-hidden={label ? undefined : true}
    >
      {count > 99 ? "99+" : count}
    </span>
  );
}
