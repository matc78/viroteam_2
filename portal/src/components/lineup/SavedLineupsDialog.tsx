"use client";

import { useState } from "react";
import { Button } from "@/components/ui/Button";
import { EmptyState } from "@/components/ui/EmptyState";
import { Icon } from "@/components/ui/icons";
import { StatusBadge } from "@/components/ui/StatusBadge";
import { lineupCopy } from "@/lib/copy/lineupCopy";
import { savedLineupFilledLabel, savedLineupWarningLabels } from "@/lib/lineup/lineupDialogs";
import type { LineupSport } from "@/lib/lineup/lineupFormations";
import { lineupPlayerStatus, type LineupEvent } from "@/lib/lineup/lineupLogic";
import type { SavedLineup } from "@/lib/lineup/lineupTypes";
import type { SavedLineupTileData } from "@/lib/lineup/matchLineupState";
import type { LineupBoardPlayer } from "./LineupBoard";
import { LineupDialogShell } from "./LineupDialogShell";
import { VOLLEY_ZONE_DISPLAY_ORDER, lineupPositionStyle, lineupVolleyCellStyle } from "./lineupLayout";
import { LineupPitchSvg } from "./LineupPitchSvg";
import { LineupPlayerToken } from "./LineupPlayerToken";
import styles from "./LineupDialog.module.css";
import { useLoadingActivity } from "@/lib/ui/loadingActivity";

type SavedLineupsDialogProps = {
  /** Sport de compo du club (fond du mini-terrain). */
  sport: LineupSport;
  /** Match : statuts des joueurs (pastilles grisées si non dispo). */
  event: LineupEvent;
  /** Infos d'affichage des membres (initiales), indexées par id de fiche. */
  players: Record<string, LineupBoardPlayer>;
  /** Compos de l'équipe avec alertes et formation (`buildSavedLineupTileData`). */
  tiles: readonly SavedLineupTileData[];
  /** Chargement en cours des compos. */
  loading?: boolean;
  /** La lecture des compos a échoué. */
  loadFailed?: boolean;
  /** Charge la compo sur le match (le dialog se ferme ensuite). */
  onLoad: (lineup: SavedLineup) => void;
  /** Supprime la compo ; rejette en cas d'échec. */
  onDelete: (lineup: SavedLineup) => Promise<void>;
  /** Fermeture. */
  onClose: () => void;
};

type MiniSpotProps = { memberId: string | undefined; event: LineupEvent; players: Record<string, LineupBoardPlayer> };

/** Pastille d'un joueur du mini-terrain (grisée si non dispo), ou cercle vide. */
function MiniSpot({ memberId, event, players }: MiniSpotProps) {
  if (memberId === undefined) return <span className={styles.miniEmpty} aria-hidden="true" />;
  const status = lineupPlayerStatus(event, memberId);
  return (
    <LineupPlayerToken
      mini
      initials={players[memberId]?.initials ?? lineupCopy.unknownMemberInitial}
      // Non convoqué = non dispo : grisé comme un absent.
      status={status === "notConvoked" ? "absent" : status}
      showAbsentBadge={false}
    />
  );
}

/** Mini-terrain d'une compo enregistrée : initiales à leur place (décoratif). */
function MiniLineup({ sport, tile, event, players }: Pick<SavedLineupsDialogProps, "sport" | "event" | "players"> & { tile: SavedLineupTileData }) {
  const { lineup, formation } = tile;
  return (
    <div className={styles.mini} aria-hidden="true">
      <LineupPitchSvg sport={formation === null ? "volleyball" : sport} formation={formation} compact>
        {formation === null
          ? VOLLEY_ZONE_DISPLAY_ORDER.map((zone, index) => (
              <div key={zone} className={styles.miniCell} style={lineupVolleyCellStyle(index)}>
                <MiniSpot memberId={lineup.slots.zones[zone]} event={event} players={players} />
              </div>
            ))
          : formation.positions.map((position) => (
              <div key={position.slot} className={styles.miniSpot} style={lineupPositionStyle(position)}>
                <MiniSpot memberId={lineup.slots.zones[position.slot]} event={event} players={players} />
              </div>
            ))}
      </LineupPitchSvg>
      {formation === null ? (
        <div className={styles.miniLibero}>
          <MiniSpot memberId={lineup.slots.liberoId ?? undefined} event={event} players={players} />
        </div>
      ) : null}
    </div>
  );
}

/**
 * Dialog « Compos enregistrées » (miroir de `LineupSavedSheet` et
 * `MatchLineupListTile`) : une tuile par compo (mini-terrain, nom, cases
 * remplies, alertes), clic pour charger, corbeille avec confirmation en ligne.
 */
export function SavedLineupsDialog({
  sport,
  event,
  players,
  tiles,
  loading = false,
  loadFailed = false,
  onLoad,
  onDelete,
  onClose,
}: SavedLineupsDialogProps) {
  const [confirmingId, setConfirmingId] = useState<string | null>(null);
  const [deleting, setDeleting] = useState(false);
  const [deleteError, setDeleteError] = useState(false);
  // Tuile dont la confirmation vient d'être annulée : sa corbeille reprend le focus.
  const [refocusTrashId, setRefocusTrashId] = useState<string | null>(null);
  useLoadingActivity(loading);

  async function confirmDelete(lineup: SavedLineup) {
    setDeleting(true);
    setDeleteError(false);
    try {
      await onDelete(lineup);
      setConfirmingId(null);
    } catch {
      setDeleteError(true);
    } finally {
      setDeleting(false);
    }
  }

  let body;
  if (loading) {
    body = <EmptyState>{lineupCopy.savedLoading}</EmptyState>;
  } else if (loadFailed) {
    body = (
      <p className={styles.error} role="alert">
        {lineupCopy.loadError}
      </p>
    );
  } else if (tiles.length === 0) {
    body = (
      <EmptyState title={lineupCopy.savedEmpty} variant="block">
        {lineupCopy.savedEmptyHint}
      </EmptyState>
    );
  } else {
    body = (
      <ul className={styles.list}>
        {tiles.map((tile) => {
          const { lineup } = tile;
          const warnings = savedLineupWarningLabels(tile.warnings);
          if (confirmingId === lineup.id) {
            return (
              <li key={lineup.id} className={styles.tile} data-confirming="">
                <p className={styles.text} role="alert">
                  {lineupCopy.deleteConfirm(lineup.name)}
                </p>
                <div className={styles.actions}>
                  <Button
                    autoFocus
                    disabled={deleting}
                    onClick={() => {
                      setRefocusTrashId(lineup.id);
                      setConfirmingId(null);
                    }}
                  >
                    {lineupCopy.cancelDelete}
                  </Button>
                  <Button variant="danger" disabled={deleting} onClick={() => void confirmDelete(lineup)}>
                    {lineupCopy.confirmDelete}
                  </Button>
                </div>
                {deleteError ? (
                  <p className={styles.error} role="alert">
                    {lineupCopy.deleteFailed}
                  </p>
                ) : null}
              </li>
            );
          }
          return (
            <li key={lineup.id} className={styles.tile}>
              <button
                type="button"
                className={styles.load}
                aria-label={lineupCopy.avatarsSemantics(
                  lineup.name,
                  tile.warnings.unavailable,
                  tile.warnings.unconfirmed,
                )}
                onClick={() => {
                  onLoad(lineup);
                  onClose();
                }}
              >
                <MiniLineup sport={sport} tile={tile} event={event} players={players} />
                <span className={styles.tileText} aria-hidden="true">
                  <span className={styles.tileName}>{lineup.name}</span>
                  <span className={styles.tileFilled}>{savedLineupFilledLabel(lineup, tile.formation)}</span>
                  {warnings.length === 0 ? null : (
                    <span className={styles.badges}>
                      {warnings.map((warning) => (
                        <StatusBadge key={warning.label} tone={warning.tone}>
                          {warning.label}
                        </StatusBadge>
                      ))}
                    </span>
                  )}
                </span>
              </button>
              <button
                type="button"
                className={styles.trash}
                autoFocus={refocusTrashId === lineup.id}
                aria-label={lineupCopy.deleteTooltip}
                onClick={() => {
                  setDeleteError(false);
                  setConfirmingId(lineup.id);
                }}
              >
                <Icon name="trash" size={18} />
              </button>
            </li>
          );
        })}
      </ul>
    );
  }

  return (
    <LineupDialogShell title={lineupCopy.savedSheetTitle} onClose={onClose} size="wide">
      {body}
    </LineupDialogShell>
  );
}
