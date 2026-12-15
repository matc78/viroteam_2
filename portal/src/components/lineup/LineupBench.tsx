import { useId } from "react";
import { Button } from "@/components/ui/Button";
import { EmptyState } from "@/components/ui/EmptyState";
import { Icon } from "@/components/ui/icons";
import { StatusBadge } from "@/components/ui/StatusBadge";
import { lineupCopy } from "@/lib/copy/lineupCopy";
import { lineupBenchPlayerLabel, lineupPlayerName } from "@/lib/lineup/lineupA11y";
import {
  formatBenchDisplayName,
  lineupBenchIds,
  lineupPlayerStatus,
  lineupSpotOf,
  type LineupEvent,
} from "@/lib/lineup/lineupLogic";
import { isLineupEmpty, type LineupSlots } from "@/lib/lineup/lineupTypes";
import type { MatchLineupAction } from "@/lib/lineup/matchLineupState";
import type { LineupBoardPlayer } from "./LineupBoard";
import { LineupPlayerToken } from "./LineupPlayerToken";
import {
  LINEUP_DRAG_HANDLE_ATTRIBUTE,
  LINEUP_DROP_ATTRIBUTE,
  lineupBenchPlayerDropValue,
  lineupDropValue,
  type LineupDragSourceProps,
} from "./useLineupDrag";
import styles from "./LineupBench.module.css";

/**
 * Longueur max du libellé dense d'une tuile (≈ largeur d'une colonne de la
 * grille) ; le CSS coupe proprement au-delà.
 */
const BENCH_NAME_MAX_CHARS = 32;

type LineupBenchProps = {
  event: LineupEvent;
  slots: LineupSlots;
  players: Record<string, LineupBoardPlayer>;
  selectedId: string | null;
  dispatch: (action: MatchLineupAction) => void;
  /** Valeur `data-lineup-drop` survolée pendant un glisser. */
  hoverValue: string | null;
  /** Gestionnaires du glisser d'un remplaçant. */
  dragSource: (memberId: string) => LineupDragSourceProps;
};

/**
 * Banc « Disponibles » (miroir de `LineupBench`) : en-tête avec le nombre de
 * remplaçants et « Au banc » quand un titulaire est sélectionné, grille de
 * tuiles (clic = sélection / échange, glisser vers une case). Tout le banc
 * reçoit un titulaire déposé ; un remplaçant non absent reçoit un titulaire
 * pour un échange.
 */
export function LineupBench({ event, slots, players, selectedId, dispatch, hoverValue, dragSource }: LineupBenchProps) {
  const titleId = useId();
  const benchIds = lineupBenchIds(event, slots);
  const selectedOnCourt = selectedId !== null && lineupSpotOf(slots, selectedId) !== null;
  const benchValue = lineupDropValue({ kind: "bench" });

  let body;
  if (benchIds.length === 0 && !isLineupEmpty(slots)) {
    body = <p className={styles.allPlaced}>{lineupCopy.benchAllPlaced}</p>;
  } else if (benchIds.length === 0) {
    body = <EmptyState title={lineupCopy.benchEmpty} variant="block">{lineupCopy.benchEmptyHint}</EmptyState>;
  } else {
    body = (
      <ul className={styles.grid}>
        {benchIds.map((memberId) => {
          const player = players[memberId];
          const status = lineupPlayerStatus(event, memberId);
          const absent = status === "absent";
          const dropValue = lineupBenchPlayerDropValue(memberId);
          const label = formatBenchDisplayName({
            firstName: player?.firstName ?? lineupCopy.unknownMemberInitial,
            lastName: player?.lastName ?? "",
            maxChars: BENCH_NAME_MAX_CHARS,
          });
          const selected = selectedId === memberId;
          return (
            <li key={memberId}>
              <button
                type="button"
                className={styles.tile}
                aria-label={lineupBenchPlayerLabel(lineupPlayerName(player), status)}
                aria-pressed={selected}
                data-absent={absent ? "" : undefined}
                data-hover={hoverValue === dropValue ? "" : undefined}
                {...(absent ? {} : { [LINEUP_DROP_ATTRIBUTE]: dropValue, ...dragSource(memberId) })}
                onClick={() => dispatch({ type: "tapPlayer", memberId })}
              >
                <span className={styles.handle} {...(absent ? {} : { [LINEUP_DRAG_HANDLE_ATTRIBUTE]: "" })}>
                  <LineupPlayerToken
                    initials={player?.initials ?? lineupCopy.unknownMemberInitial}
                    status={status}
                    selected={selected}
                    compact
                    showAbsentBadge={false}
                  />
                </span>
                <span className={styles.name} aria-hidden="true">
                  {label}
                </span>
                {absent ? (
                  <StatusBadge tone="danger" className={styles.absent}>
                    {lineupCopy.absentBadge}
                  </StatusBadge>
                ) : null}
              </button>
            </li>
          );
        })}
      </ul>
    );
  }

  return (
    <section
      className={styles.bench}
      aria-labelledby={titleId}
      {...{ [LINEUP_DROP_ATTRIBUTE]: benchValue }}
      data-hover={hoverValue === benchValue ? "" : undefined}
    >
      <header className={styles.header}>
        <h2 id={titleId} className={styles.title}>
          {lineupCopy.benchTitle}
          {benchIds.length > 0 ? <span className={styles.count}>{benchIds.length}</span> : null}
        </h2>
        {selectedOnCourt ? (
          <Button variant="ghost" size="sm" onClick={() => dispatch({ type: "benchSelected" })}>
            <Icon name="arrowDown" size={16} />
            {lineupCopy.benchSelectedAction}
          </Button>
        ) : null}
      </header>
      {body}
    </section>
  );
}
