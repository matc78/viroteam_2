"use client";

import { useEffect, useRef } from "react";
import { usePathname, useRouter, useSearchParams } from "next/navigation";
import { isPortalRoutePath } from "@/lib/dashboard/portalRoute";

/**
 * Ouvre l’import CSV quand l’URL porte `?import=1` (renvoi depuis l’app),
 * une seule fois, une fois chargées les données du club visé par le lien
 * (`clubId` de l’URL), puis retire ce seul paramètre de l’URL — uniquement
 * sur `/members` (panneau keep-alive). Sans droit d’import ici (petit
 * écran), `onUnavailable` explique pourquoi.
 */
export function ImportQueryOpener({
  clubId,
  canImport,
  onOpen,
  onUnavailable,
}: {
  /** Club actif dont les membres sont chargés, `null` tant que ça charge. */
  clubId: string | null;
  canImport: boolean;
  onOpen: () => void;
  onUnavailable: () => void;
}) {
  const searchParams = useSearchParams();
  const router = useRouter();
  const pathname = usePathname();
  const requested = searchParams.get("import") === "1";
  const targetClubId = searchParams.get("clubId");
  const handledRef = useRef(false);
  const onOpenRef = useRef(onOpen);
  const onUnavailableRef = useRef(onUnavailable);
  useEffect(() => {
    onOpenRef.current = onOpen;
    onUnavailableRef.current = onUnavailable;
  });

  useEffect(() => {
    // Keep-alive : n’ouvrir / stripper `?import=1` que sur Membres.
    if (!isPortalRoutePath(pathname, "/members")) return;
    if (!requested) {
      handledRef.current = false;
      return;
    }
    if (handledRef.current || !clubId) return;
    // Lien vers un autre club : attendre que le club actif suive l’URL.
    if (targetClubId && targetClubId !== clubId) return;
    handledRef.current = true;
    if (canImport) onOpenRef.current();
    else onUnavailableRef.current();
    const next = new URLSearchParams(searchParams.toString());
    next.delete("import");
    const query = next.toString();
    router.replace(query ? `${pathname}?${query}` : pathname, {
      scroll: false,
    });
  }, [requested, clubId, targetClubId, canImport, searchParams, router, pathname]);

  return null;
}
