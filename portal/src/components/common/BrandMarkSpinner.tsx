import { BrandMark } from "@/components/BrandMark";
import styles from "./BrandMarkSpinner.module.css";

type BrandMarkSpinnerProps = {
  /** Taille d’affichage en pixels (défaut 18, adapté aux boutons). */
  size?: number;
  /**
   * `onDark` : logo clair (boutons primaires).
   * `default` : logo tel quel.
   */
  tone?: "default" | "onDark";
  className?: string;
};

/**
 * Logo ViroTeam en rotation continue — remplace les spinners circulaires
 * dans les boutons et CTA.
 */
export function BrandMarkSpinner({
  size = 18,
  tone = "default",
  className,
}: BrandMarkSpinnerProps) {
  return (
    <BrandMark
      size={size}
      className={[
        styles.spin,
        tone === "onDark" ? styles.onDark : "",
        className ?? "",
      ]
        .filter(Boolean)
        .join(" ")}
      priority={false}
    />
  );
}
