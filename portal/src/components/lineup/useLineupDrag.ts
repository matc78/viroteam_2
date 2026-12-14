import { useEffect, useRef, useState, type MouseEvent, type PointerEvent } from "react";
import type { LineupSpot } from "@/lib/lineup/lineupLogic";
import { lineupMemberIds, type LineupSlots } from "@/lib/lineup/lineupTypes";
import type { MatchLineupAction } from "@/lib/lineup/matchLineupState";

/** Attribut posé sur chaque cible de dépôt (`zone:3`, `libero`, `bench`, `player:<id>`). */
export const LINEUP_DROP_ATTRIBUTE = "data-lineup-drop";

/** Attribut d'une poignée de glisser au toucher (case occupée, avatar du banc). */
export const LINEUP_DRAG_HANDLE_ATTRIBUTE = "data-lineup-drag-handle";

/** Déplacement (px) au-delà duquel un appui devient un glisser. */
const DRAG_THRESHOLD = 6;

/** Cible de dépôt : une place (case, libéro, banc) ou un remplaçant du banc. */
export type LineupDropTarget = { kind: "spot"; spot: LineupSpot } | { kind: "benchPlayer"; memberId: string };

/** Valeur de `data-lineup-drop` pour une place. */
export function lineupDropValue(spot: LineupSpot): string {
  switch (spot.kind) {
    case "zone":
      return `zone:${spot.zone}`;
    case "libero":
      return "libero";
    case "bench":
      return "bench";
  }
}

/** Valeur de `data-lineup-drop` d'un remplaçant (échange avec un titulaire). */
export function lineupBenchPlayerDropValue(memberId: string): string {
  return `player:${memberId}`;
}

/** Lit une valeur de `data-lineup-drop` ; `null` si absente ou illisible. */
export function parseLineupDropTarget(value: string | null | undefined): LineupDropTarget | null {
  if (value === null || value === undefined) return null;
  if (value === "libero") return { kind: "spot", spot: { kind: "libero" } };
  if (value === "bench") return { kind: "spot", spot: { kind: "bench" } };
  if (value.startsWith("player:")) {
    const memberId = value.slice("player:".length);
    return memberId === "" ? null : { kind: "benchPlayer", memberId };
  }
  const zone = /^zone:(\d+)$/.exec(value);
  return zone === null ? null : { kind: "spot", spot: { kind: "zone", zone: Number(zone[1]) } };
}

/**
 * Action du reducer pour un dépôt de `memberId` sur `target`, ou `null` si
 * la cible le refuse (comme les `onWillAccept` de l'app) : sa propre case,
 * le banc pour un remplaçant, un remplaçant pour un autre remplaçant. Les
 * règles métier (absent, case hors formation) restent dans le reducer.
 */
export function lineupDropAction(
  slots: LineupSlots,
  memberId: string,
  target: LineupDropTarget,
): MatchLineupAction | null {
  const onCourt = lineupMemberIds(slots).has(memberId);
  if (target.kind === "benchPlayer") {
    if (!onCourt || target.memberId === memberId) return null;
    return { type: "swapWithStarter", benchMemberId: target.memberId, starterId: memberId };
  }
  const { spot } = target;
  switch (spot.kind) {
    case "bench":
      return onCourt ? { type: "drop", memberId, spot } : null;
    case "zone":
      return slots.zones[spot.zone] === memberId ? null : { type: "drop", memberId, spot };
    case "libero":
      return slots.liberoId === memberId ? null : { type: "drop", memberId, spot };
  }
}

/** Glisser en cours : joueur et position du pointeur (fantôme). */
export type LineupDragState = { memberId: string; x: number; y: number };

/** Gestionnaires à poser sur un jeton glissable. */
export type LineupDragSourceProps = {
  onPointerDown: (event: PointerEvent<HTMLElement>) => void;
  onPointerMove: (event: PointerEvent<HTMLElement>) => void;
  onPointerUp: (event: PointerEvent<HTMLElement>) => void;
  onPointerCancel: () => void;
  onLostPointerCapture: () => void;
  onClickCapture: (event: MouseEvent<HTMLElement>) => void;
};

/**
 * `true` si `event` (écouté sur `window` pendant un glisser) doit l'annuler :
 * Échap, pointeur relâché ou annulé, capture perdue. Rattrape un jeton qui
 * perd ses gestionnaires en plein glisser (remplaçant devenu absent en
 * direct) : sans ça, le fantôme resterait figé.
 */
export function lineupDragShouldReset(event: { type: string; key?: string }): boolean {
  switch (event.type) {
    case "keydown":
      return event.key === "Escape";
    case "pointerup":
    case "pointercancel":
    case "lostpointercapture":
      return true;
    default:
      return false;
  }
}

/** Événements de `window` écoutés pendant un glisser (voir `lineupDragShouldReset`). */
export const LINEUP_DRAG_RESET_EVENTS = ["keydown", "pointerup", "pointercancel", "lostpointercapture"] as const;

type Pending = { memberId: string; pointerId: number; startX: number; startY: number; dragging: boolean };

/** Valeur `data-lineup-drop` de la cible sous le pointeur (le fantôme ne capte pas le pointeur). */
function dropValueAt(x: number, y: number): string | null {
  const element = document.elementFromPoint(x, y);
  const target = element?.closest(`[${LINEUP_DROP_ATTRIBUTE}]`);
  return target?.getAttribute(LINEUP_DROP_ATTRIBUTE) ?? null;
}

/**
 * Glisser-déposer maison en Pointer Events (modèle `WhiteboardEditor`) : un
 * appui suivi d'un déplacement de plus de 6 px devient un glisser ; la
 * cible survolée est exposée (`hoverValue`) et le dépôt appelle `onDrop`.
 * Le clic qui suit un glisser est absorbé ; un simple clic (ou Entrée) reste
 * le chemin principal. Au toucher, un glisser ne part que d'une poignée
 * (`data-lineup-drag-handle`) pour laisser défiler la page ailleurs.
 * Échap, ou la perte de la capture du pointeur, annule le glisser.
 */
export function useLineupDrag(onDrop: (memberId: string, target: LineupDropTarget) => void) {
  const pending = useRef<Pending | null>(null);
  const suppressClick = useRef(false);
  const [drag, setDrag] = useState<LineupDragState | null>(null);
  const [hoverValue, setHoverValue] = useState<string | null>(null);

  function reset() {
    pending.current = null;
    setDrag(null);
    setHoverValue(null);
  }

  const dragging = drag !== null;
  useEffect(() => {
    if (!dragging) return;
    // Passe après les gestionnaires du jeton (dépôt déjà traité) ; remet à
    // zéro même si le jeton n'a plus de gestionnaires.
    function handle(event: Event) {
      if (!lineupDragShouldReset(event as Event & { key?: string })) return;
      if (event.type === "keydown") {
        // Le clic émis au relâchement ne doit pas sélectionner le joueur.
        suppressClick.current = true;
        window.addEventListener(
          "pointerup",
          () => window.setTimeout(() => (suppressClick.current = false), 0),
          { once: true },
        );
      }
      pending.current = null;
      setDrag(null);
      setHoverValue(null);
    }
    for (const type of LINEUP_DRAG_RESET_EVENTS) window.addEventListener(type, handle);
    return () => {
      for (const type of LINEUP_DRAG_RESET_EVENTS) window.removeEventListener(type, handle);
    };
  }, [dragging]);

  /** Gestionnaires d'un jeton glissable portant `memberId`. */
  function sourceProps(memberId: string): LineupDragSourceProps {
    return {
      onPointerDown(event) {
        if (event.button !== 0) return;
        const fromHandle = (event.target as Element).closest(`[${LINEUP_DRAG_HANDLE_ATTRIBUTE}]`) !== null;
        if (event.pointerType !== "mouse" && !fromHandle) return;
        event.currentTarget.setPointerCapture(event.pointerId);
        pending.current = {
          memberId,
          pointerId: event.pointerId,
          startX: event.clientX,
          startY: event.clientY,
          dragging: false,
        };
      },
      onPointerMove(event) {
        const current = pending.current;
        if (current === null || current.pointerId !== event.pointerId) return;
        if (!current.dragging) {
          const distance = Math.hypot(event.clientX - current.startX, event.clientY - current.startY);
          if (distance < DRAG_THRESHOLD) return;
          current.dragging = true;
        }
        setDrag({ memberId: current.memberId, x: event.clientX, y: event.clientY });
        setHoverValue(dropValueAt(event.clientX, event.clientY));
      },
      onPointerUp(event) {
        const current = pending.current;
        if (current === null || current.pointerId !== event.pointerId) return;
        if (current.dragging) {
          suppressClick.current = true;
          // Le clic n'est pas toujours émis (pointeur relâché hors du jeton).
          window.setTimeout(() => {
            suppressClick.current = false;
          }, 0);
          const target = parseLineupDropTarget(dropValueAt(event.clientX, event.clientY));
          if (target !== null) onDrop(current.memberId, target);
        }
        reset();
      },
      onPointerCancel() {
        reset();
      },
      onLostPointerCapture() {
        reset();
      },
      onClickCapture(event) {
        if (!suppressClick.current) return;
        suppressClick.current = false;
        event.preventDefault();
        event.stopPropagation();
      },
    };
  }

  return { drag, hoverValue, sourceProps };
}
