import { ViroLogoLoader } from "@/components/common/ViroLogoLoader";
import styles from "./PageLoadOverlay.module.css";

type PageLoadOverlayProps = {
  /** Message accessible (sr-only). */
  message?: string;
};

/** Voile plein écran avec le loader logo ViroTeam (assemblage). */
export function PageLoadOverlay({
  message = "Chargement…",
}: PageLoadOverlayProps) {
  return (
    <div className={styles.veil} role="status" aria-live="polite">
      <ViroLogoLoader size={56} label={message} />
      <span className="sr-only">{message}</span>
    </div>
  );
}
