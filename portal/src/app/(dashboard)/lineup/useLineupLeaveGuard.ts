"use client";

import { useEffect, useRef } from "react";
import { lineupLeaveDestination } from "@/lib/lineup/matchLineupPage";

/**
 * Tant que `active` est vrai, intercepte les clics sur les liens internes qui
 * quittent la page (sidebar, planning…) et appelle `onLeaveAttempt` avec la
 * destination au lieu de naviguer. Écoute en capture sur le document, donc
 * avant les gestionnaires React des liens. Ignore les clics modifiés (nouvel
 * onglet), le bouton du milieu et les liens `target` ≠ `_self`.
 */
export function useLineupLeaveGuard(active: boolean, onLeaveAttempt: (href: string) => void): void {
  const callbackRef = useRef(onLeaveAttempt);
  useEffect(() => {
    callbackRef.current = onLeaveAttempt;
  }, [onLeaveAttempt]);

  useEffect(() => {
    if (!active) return;
    function onClick(event: MouseEvent) {
      if (event.defaultPrevented || event.button !== 0) return;
      if (event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return;
      const anchor = event.target instanceof Element ? event.target.closest("a[href]") : null;
      if (!(anchor instanceof HTMLAnchorElement)) return;
      if (anchor.target !== "" && anchor.target !== "_self") return;
      if (anchor.hasAttribute("download")) return;
      const destination = lineupLeaveDestination(anchor.href, window.location.href);
      if (destination === null) return;
      event.preventDefault();
      event.stopPropagation();
      callbackRef.current(destination);
    }
    document.addEventListener("click", onClick, true);
    return () => document.removeEventListener("click", onClick, true);
  }, [active]);
}
