"use client";

import { useLayoutEffect, useState, type RefObject } from "react";
import {
  ANCHORED_POPOVER_FALLBACK_WIDTH_PX,
  computeAnchoredPosition,
} from "@/lib/planning/anchoredPopoverPosition";
import type { CreateEventDraft } from "./PlanningCalendar";

/** Position ancrée du dialog à côté de la sélection (recalcul au resize). */
export function useNewEventDialogPosition({
  anchor,
  panelRef,
  /** Déclencheurs de recalcul : miroir des dépendances du layout d'origine. */
  layoutDeps,
}: {
  anchor: CreateEventDraft["anchor"] | null;
  panelRef: RefObject<HTMLDivElement | null>;
  layoutDeps: unknown[];
}) {
  const [position, setPosition] = useState<{
    left: number;
    top: number;
    side: "left" | "right";
  } | null>(() => {
    if (typeof window === "undefined" || !anchor) return null;
    return computeAnchoredPosition(
      anchor,
      ANCHORED_POPOVER_FALLBACK_WIDTH_PX,
      480,
    );
  });

  useLayoutEffect(() => {
    function updatePosition() {
      if (!anchor) {
        setPosition(null);
        return;
      }
      const panel = panelRef.current;
      const width = panel?.offsetWidth || ANCHORED_POPOVER_FALLBACK_WIDTH_PX;
      const height = panel?.offsetHeight || 480;
      setPosition(computeAnchoredPosition(anchor, width, height));
    }
    updatePosition();
    window.addEventListener("resize", updatePosition);
    return () => window.removeEventListener("resize", updatePosition);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [anchor, ...layoutDeps]);

  return position;
}
