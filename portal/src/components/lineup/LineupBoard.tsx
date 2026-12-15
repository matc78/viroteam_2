"use client";

import type { CSSProperties, ReactNode } from "react";
import { EmptyState } from "@/components/ui/EmptyState";
import { Icon } from "@/components/ui/icons";
import { lineupCopy } from "@/lib/copy/lineupCopy";
import { lineupBoardDescription, lineupPlayerName, lineupSlotLabel } from "@/lib/lineup/lineupA11y";
import {
  formationLabel,
  formationSlotCount,
  lineupFormationsFor,
  positionShortLabel,
  resolveLineupFormation,
  type LineupFormation,
  type LineupPosition,
  type LineupSport,
} from "@/lib/lineup/lineupFormations";
import { lineupPlayerStatus, type LineupEvent, type LineupSpot } from "@/lib/lineup/lineupLogic";
import { lineupFilledCount, type LineupBoardPlayer, type LineupSlots } from "@/lib/lineup/lineupTypes";
import { lineupStarterSlotCount } from "@/lib/lineup/matchLineupPage";
import {
  matchLineupViewedSlots,
  type MatchLineupAction,
  type MatchLineupCoachTab,
  type MatchLineupState,
} from "@/lib/lineup/matchLineupState";
import { LineupBench } from "./LineupBench";
import { LineupCoachTabs } from "./LineupCoachTabs";
import { LineupPitchSvg } from "./LineupPitchSvg";
import { VOLLEY_ZONE_DISPLAY_ORDER, lineupPositionStyle, lineupVolleyCellStyle } from "./lineupLayout";
import { LineupEmptySpot, LineupPlayerToken } from "./LineupPlayerToken";
import {
  LINEUP_DRAG_HANDLE_ATTRIBUTE,
  LINEUP_DROP_ATTRIBUTE,
  lineupDropAction,
  lineupDropValue,
  useLineupDrag,
  type LineupDragSourceProps,
} from "./useLineupDrag";
import styles from "./LineupBoard.module.css";

export type { LineupBoardPlayer };

/** Au-delà de 11 titulaires, jetons compacts pour que les lignes tiennent. */
const COMPACT_SLOT_COUNT = 11;

/** Libellé sous le jeton ou dans la case vide : numéro au rugby, sinon poste abrégé. */
function positionTag(position: LineupPosition): string {
  return position.number === null ? positionShortLabel(position.role) : String(position.number);
}

/** Contexte commun des cases d'un terrain affiché. */
type SlotContext = {
  event: LineupEvent;
  players: Record<string, LineupBoardPlayer>;
  /** `null` : onglet d'un collègue, lecture seule (aucun bouton). */
  interactive: {
    selectedId: string | null;
    dispatch: (action: MatchLineupAction) => void;
    hoverValue: string | null;
    draggingId: string | null;
    dragSource: (memberId: string) => LineupDragSourceProps;
  } | null;
};

type LineupSlotProps = {
  context: SlotContext;
  spot: LineupSpot;
  occupantId: string | null;
  /** Poste de la formation, `null` pour une zone de volley ou le libéro. */
  position: LineupPosition | null;
  /** Texte de la case vide (numéro de zone, poste abrégé, « L »). */
  emptyLabel: string;
  compact: boolean;
  className: string;
  style?: CSSProperties;
};

/**
 * Case du terrain : bouton dans mon onglet (clic = placement / sélection,
 * cible et source de glisser), simple élément libellé en lecture seule.
 */
function LineupSlot({ context, spot, occupantId, position, emptyLabel, compact, className, style }: LineupSlotProps) {
  const { event, players, interactive } = context;
  const player = occupantId === null ? undefined : players[occupantId];
  const libero = spot.kind === "libero";
  const label = lineupSlotLabel({
    spot,
    position,
    playerName: occupantId === null ? null : lineupPlayerName(player),
  });
  const dropValue = lineupDropValue(spot);
  const hovered = interactive !== null && interactive.hoverValue === dropValue;
  const selected = interactive !== null && occupantId !== null && interactive.selectedId === occupantId;
  const awaiting = interactive !== null && interactive.selectedId !== null && occupantId === null;

  const content =
    occupantId === null ? (
      <LineupEmptySpot label={emptyLabel} highlighted={hovered || awaiting} libero={libero} compact={compact} />
    ) : (
      <LineupPlayerToken
        initials={player?.initials ?? lineupCopy.unknownMemberInitial}
        status={lineupPlayerStatus(event, occupantId)}
        name={libero ? undefined : player?.firstName}
        positionTag={position === null ? undefined : positionTag(position)}
        selected={selected || hovered}
        compact={compact || libero}
        libero={libero}
        showAbsentBadge={position === null && !libero}
      />
    );
  const inner = libero ? (
    <>
      {content}
      <span className={styles.liberoText} aria-hidden="true">
        <span className={styles.liberoTitle}>{lineupCopy.liberoLabel}</span>
        {player !== undefined && player.firstName !== "" ? (
          <span className={styles.liberoName}>{player.firstName}</span>
        ) : null}
      </span>
    </>
  ) : (
    content
  );

  if (interactive === null) {
    return (
      <div className={className} style={style} role="img" aria-label={label}>
        {inner}
      </div>
    );
  }

  const { selectedId, dispatch, draggingId, dragSource } = interactive;
  return (
    <button
      type="button"
      className={className}
      style={style}
      aria-label={label}
      aria-pressed={occupantId === null ? undefined : selected}
      data-lineup-slot=""
      data-hover={hovered ? "" : undefined}
      data-awaiting={awaiting ? "" : undefined}
      data-dragging={occupantId !== null && draggingId === occupantId ? "" : undefined}
      {...{ [LINEUP_DROP_ATTRIBUTE]: dropValue }}
      {...(occupantId === null ? {} : { [LINEUP_DRAG_HANDLE_ATTRIBUTE]: "", ...dragSource(occupantId) })}
      onClick={() =>
        // Avec une sélection : placement (échange si la case est prise) ;
        // sinon le clic sélectionne l'occupant.
        dispatch(
          selectedId === null && occupantId !== null
            ? { type: "tapPlayer", memberId: occupantId }
            : { type: "tapSpot", spot },
        )
      }
    >
      {inner}
    </button>
  );
}

/** Demi-terrain de volley : 6 zones dans le terrain, libéro derrière la ligne de fond. */
function VolleyCourt({ slots, context }: { slots: LineupSlots; context: SlotContext }) {
  return (
    <div className={styles.volley}>
      <LineupPitchSvg sport="volleyball" formation={null}>
        {VOLLEY_ZONE_DISPLAY_ORDER.map((zone, index) => (
          <LineupSlot
            key={zone}
            context={context}
            spot={{ kind: "zone", zone }}
            occupantId={slots.zones[zone] ?? null}
            position={null}
            emptyLabel={String(zone)}
            compact={false}
            className={styles.zone}
            style={lineupVolleyCellStyle(index)}
          />
        ))}
      </LineupPitchSvg>
      <div className={styles.liberoRow}>
        <LineupSlot
          context={context}
          spot={{ kind: "libero" }}
          occupantId={slots.liberoId}
          position={null}
          emptyLabel="L"
          compact
          className={styles.libero}
        />
      </div>
    </div>
  );
}

type FormationPitchProps = {
  sport: LineupSport;
  formation: LineupFormation;
  slots: LineupSlots;
  context: SlotContext;
  onFormationClick?: () => void;
};

/** Terrain entier d'un sport à formation : une case par poste, pastille de formation. */
function FormationPitch({ sport, formation, slots, context, onFormationClick }: FormationPitchProps) {
  const compact = formationSlotCount(formation) > COMPACT_SLOT_COUNT;
  const label = formationLabel(formation);
  const pillClickable = context.interactive !== null && onFormationClick !== undefined;
  return (
    <LineupPitchSvg sport={sport} formation={formation}>
      {formation.positions.map((position) => (
        <LineupSlot
          key={position.slot}
          context={context}
          spot={{ kind: "zone", zone: position.slot }}
          occupantId={slots.zones[position.slot] ?? null}
          position={position}
          emptyLabel={positionTag(position)}
          compact={compact}
          className={compact ? `${styles.post} ${styles.postCompact}` : styles.post}
          style={lineupPositionStyle(position)}
        />
      ))}
      {lineupFormationsFor(sport).length > 1 ? (
        pillClickable ? (
          <button
            type="button"
            className={styles.formationPill}
            aria-label={lineupCopy.formationSemantics(label)}
            onClick={onFormationClick}
          >
            {label}
            <Icon name="chevronDown" size={14} className={styles.pillChevron} />
          </button>
        ) : (
          <span className={styles.formationPill} aria-label={lineupCopy.formationSemantics(label)} role="img">
            {label}
          </span>
        )
      ) : null}
    </LineupPitchSvg>
  );
}

type LineupBoardProps = {
  /** Sport de compo du club. */
  sport: LineupSport;
  /** Match : convocation et RSVP (statuts, banc). */
  event: LineupEvent;
  /** Infos d'affichage des membres, indexées par id de fiche. */
  players: Record<string, LineupBoardPlayer>;
  /** État de l'écran (tâche 5). */
  state: MatchLineupState;
  /** Envoi d'une action au reducer de l'écran. */
  dispatch: (action: MatchLineupAction) => void;
  /** Onglets des coachs (`buildMatchLineupCoachTabs`), vides s'il n'y a qu'un coach. */
  tabs: MatchLineupCoachTab[];
  /** Ouvre le choix de formation (pastille du terrain, mon onglet seulement). */
  onFormationClick?: () => void;
  /** Vide le terrain (gomme sous le terrain, mon onglet, dès un titulaire placé). */
  onClear?: () => void;
  /** Action principale (Soumettre / Partir de cette compo), sous le banc ou sous le terrain du collègue. */
  primaryAction?: ReactNode;
};

/**
 * Plateau de compo : onglets des coachs, terrain du sport avec ses cases et
 * banc « Disponibles » à droite (dessous sous 768 px). Mon onglet se modifie
 * au clic / Entrée (chemin principal) ou au glisser-déposer (raccourci) ;
 * l'onglet d'un collègue montre sa proposition en lecture seule, sans banc,
 * ou « Pas encore soumise ». Aucune logique métier : tout passe par
 * `dispatch`.
 */
export function LineupBoard({
  sport,
  event,
  players,
  state,
  dispatch,
  tabs,
  onFormationClick,
  onClear,
  primaryAction,
}: LineupBoardProps) {
  const { drag, hoverValue, sourceProps } = useLineupDrag((memberId, target) => {
    const action = lineupDropAction(state.slots, memberId, target);
    if (action !== null) dispatch(action);
  });

  const { viewedTab, shownSlots } = matchLineupViewedSlots(state, tabs);
  const readOnly = state.viewedCoachUid !== null;
  const myTabUid = tabs.find((tab) => tab.isMe)?.coachUid ?? "";

  const tabsBar = (
    <LineupCoachTabs
      tabs={tabs}
      selectedCoachUid={state.viewedCoachUid ?? myTabUid}
      myDraftDirty={state.dirty}
      onSelect={(tab) => dispatch({ type: "showCoach", coachUid: tab.coachUid })}
    />
  );

  if (shownSlots === null) {
    return (
      <div className={styles.root}>
        {tabsBar}
        <EmptyState title={lineupCopy.notSubmittedTitle} variant="block">
          {lineupCopy.notSubmittedHint(viewedTab?.label ?? "")}
        </EmptyState>
      </div>
    );
  }

  const formation = resolveLineupFormation(sport, shownSlots.formationId);
  const context: SlotContext = {
    event,
    players,
    interactive: readOnly
      ? null
      : {
          selectedId: state.selectedId,
          dispatch,
          hoverValue,
          draggingId: drag?.memberId ?? null,
          dragSource: sourceProps,
        },
  };
  const draggedPlayer = drag === null ? undefined : players[drag.memberId];
  // Gomme : seulement s'il y a au moins un titulaire placé sur mon terrain.
  const startersPlaced = lineupFilledCount(shownSlots, lineupStarterSlotCount(formation));
  const showClear = !readOnly && onClear !== undefined && startersPlaced > 0;

  return (
    <div className={styles.root}>
      {tabsBar}
      <div className={styles.board} data-sport={sport} data-read-only={readOnly ? "" : undefined}>
        <div
          className={styles.pitch}
          data-sport={sport}
          role="group"
          aria-label={lineupBoardDescription({ formation, slots: shownSlots })}
        >
          {formation === null ? (
            <VolleyCourt slots={shownSlots} context={context} />
          ) : (
            <FormationPitch
              sport={sport}
              formation={formation}
              slots={shownSlots}
              context={context}
              onFormationClick={onFormationClick}
            />
          )}
          {showClear ? (
            <div className={styles.pitchTools}>
              <button
                type="button"
                className={styles.clearButton}
                onClick={onClear}
              >
                <Icon name="eraser" size={18} />
                {lineupCopy.clearTooltip}
              </button>
            </div>
          ) : null}
          {readOnly && primaryAction ? <div className={styles.primaryAction}>{primaryAction}</div> : null}
        </div>
        {readOnly ? null : (
          <div className={styles.side}>
            <LineupBench
              event={event}
              slots={state.slots}
              players={players}
              selectedId={state.selectedId}
              dispatch={dispatch}
              hoverValue={hoverValue}
              dragSource={sourceProps}
            />
            {primaryAction ? <div className={styles.primaryAction}>{primaryAction}</div> : null}
          </div>
        )}
      </div>
      {drag === null ? null : (
        <div className={styles.ghost} style={{ left: drag.x, top: drag.y }} aria-hidden="true">
          <LineupPlayerToken
            initials={draggedPlayer?.initials ?? lineupCopy.unknownMemberInitial}
            status={lineupPlayerStatus(event, drag.memberId)}
            showAbsentBadge={false}
          />
        </div>
      )}
    </div>
  );
}
