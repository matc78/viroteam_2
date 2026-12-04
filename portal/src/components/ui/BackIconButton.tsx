import { Icon } from "@/components/ui/icons";
import styles from "./BackIconButton.module.css";

type BackIconButtonProps = {
  /** Libellé accessible (ex. « Toutes les équipes », « Fermer »). */
  label: string;
  onClick: () => void;
  className?: string;
};

/**
 * Flèche retour accent : fond soft permanent, effet loupe au survol.
 * Pour les vues détail équipe (Présences, panneau Équipes, classements…).
 */
export function BackIconButton({
  label,
  onClick,
  className,
}: BackIconButtonProps) {
  return (
    <button
      type="button"
      className={[styles.button, className].filter(Boolean).join(" ")}
      onClick={onClick}
      aria-label={label}
      title={label}
    >
      <Icon name="chevronLeft" size={28} />
    </button>
  );
}
