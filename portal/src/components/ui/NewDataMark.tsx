import styles from "./NewDataMark.module.css";

/**
 * Pastille « ! » posée sur un bouton Actualiser quand de nouvelles données
 * sont disponibles. Le bouton parent doit être en `position: relative`.
 */
export function NewDataMark() {
  return (
    <span className={styles.mark} aria-label="Nouvelles données disponibles">
      !
    </span>
  );
}
