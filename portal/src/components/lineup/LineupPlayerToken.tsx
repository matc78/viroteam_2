import { StatusBadge } from "@/components/ui/StatusBadge";
import { lineupCopy } from "@/lib/copy/lineupCopy";
import type { LineupPlayerStatus } from "@/lib/lineup/lineupLogic";
import styles from "./LineupPlayerToken.module.css";

type LineupPlayerTokenProps = {
  /** Initiales dans la pastille. */
  initials: string;
  /** Statut RSVP / convocation : point de réponse, absent grisé. */
  status: LineupPlayerStatus;
  /** Prénom (nom abrégé) sous la pastille ; omis si vide. */
  name?: string;
  /** Poste abrégé (ou numéro au rugby) sous le nom. */
  positionTag?: string;
  /** Surlignage de sélection (ou case survolée pendant un glisser). */
  selected?: boolean;
  /** Pastille réduite (banc, terrains de plus de 11 titulaires). */
  compact?: boolean;
  /** Teinte ambre de la case libéro. */
  libero?: boolean;
  /** Badge « Absent » sous la pastille (le banc l'affiche à côté du nom). */
  showAbsentBadge?: boolean;
  /** Pastille minuscule des mini-terrains (initiales seules, sans point de réponse). */
  mini?: boolean;
};

/**
 * Jeton joueur du plateau (miroir de `LineupPlayerChip`) : initiales, point
 * de réponse (vert présent, orange peut-être, gris sans réponse), absent
 * grisé, nom et poste abrégés. Décoratif : le libellé accessible est porté
 * par la case ou la tuile qui le contient.
 */
export function LineupPlayerToken({
  initials,
  status,
  name,
  positionTag,
  selected = false,
  compact = false,
  libero = false,
  showAbsentBadge = true,
  mini = false,
}: LineupPlayerTokenProps) {
  const absent = status === "absent";
  return (
    <span className={styles.token} data-absent={absent ? "" : undefined} aria-hidden="true">
      <span className={styles.body}>
        <span
          className={styles.circle}
          data-compact={compact ? "" : undefined}
          data-libero={libero ? "" : undefined}
          data-mini={mini ? "" : undefined}
          data-selected={selected ? "" : undefined}
        >
          {initials}
          {absent || mini ? null : <span className={styles.rsvpDot} data-status={status} />}
        </span>
        {name !== undefined && name !== "" ? <span className={styles.name}>{name}</span> : null}
      </span>
      {positionTag !== undefined ? (
        <StatusBadge tone="neutral" className={styles.tag}>
          {positionTag}
        </StatusBadge>
      ) : null}
      {showAbsentBadge && absent ? (
        <StatusBadge tone="danger" className={styles.tag}>
          {lineupCopy.absentBadge}
        </StatusBadge>
      ) : null}
    </span>
  );
}

type LineupEmptySpotProps = {
  /** Numéro de zone, poste abrégé ou « L ». */
  label: string;
  /** Mise en avant quand une sélection ou un glisser attend cette case. */
  highlighted?: boolean;
  /** Pointillés ambre (case libéro). */
  libero?: boolean;
  /** Pastille réduite. */
  compact?: boolean;
};

/** Case vide : cercle pointillé avec le numéro de zone ou le poste (décoratif). */
export function LineupEmptySpot({ label, highlighted = false, libero = false, compact = false }: LineupEmptySpotProps) {
  return (
    <span
      className={styles.empty}
      data-highlighted={highlighted ? "" : undefined}
      data-libero={libero ? "" : undefined}
      data-compact={compact ? "" : undefined}
      aria-hidden="true"
    >
      {label}
    </span>
  );
}
