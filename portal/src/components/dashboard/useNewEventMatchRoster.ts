"use client";

import { useMemo, useState } from "react";
import type {
  EventType,
  PlanningGuestDirectoryEntry,
  TeamOption,
} from "@/lib/firebase/eventService";
import { convocationsCopy } from "@/lib/copy/convocationsCopy";
import { defaultExcludedPlayerIds } from "@/lib/planning/eventConvocations";
import type { ConvocationChecklistItem } from "./ConvocationChecklist";

/**
 * État de convocation d’un match : joueurs décochés (retirés des convoqués),
 * réinitialisé au changement d’équipe / type ; les sparrings de l’équipe
 * partent décochés.
 */
export function useNewEventMatchRoster({
  isMatch,
  selectedTeam,
  peopleDirectory,
  initialType,
  initialTeam,
}: {
  isMatch: boolean;
  selectedTeam: TeamOption | null;
  peopleDirectory: Record<string, PlanningGuestDirectoryEntry>;
  initialType: EventType;
  initialTeam: TeamOption | null;
}) {
  const [excludedPlayerIds, setExcludedPlayerIds] = useState<Set<string>>(
    () => defaultExcludedPlayerIds(initialType, initialTeam),
  );

  /** Match : joueurs de l'équipe sélectionnée (id roster = id `teamMemberIds`). */
  const matchRosterItems = useMemo<ConvocationChecklistItem[]>(() => {
    if (!isMatch || !selectedTeam) return [];
    const sparrings = new Set(selectedTeam.sparringIds);
    return [...new Set(selectedTeam.playerIds.filter(Boolean))]
      .map((playerId) => {
        const entry = peopleDirectory[playerId];
        return {
          key: playerId,
          name: entry?.name.trim() || convocationsCopy.memberFallback,
          avatarUrl: entry?.avatarUrl ?? null,
          sparring: sparrings.has(playerId),
        };
      })
      .sort((left, right) => left.name.localeCompare(right.name, "fr"));
  }, [isMatch, selectedTeam, peopleDirectory]);

  const matchCheckedKeys = useMemo(
    () =>
      new Set(
        matchRosterItems
          .map((item) => item.key)
          .filter((key) => !excludedPlayerIds.has(key)),
      ),
    [matchRosterItems, excludedPlayerIds],
  );

  function handleMatchCheckedChange(nextCheckedKeys: Set<string>) {
    setExcludedPlayerIds(
      new Set(
        matchRosterItems
          .map((item) => item.key)
          .filter((key) => !nextCheckedKeys.has(key)),
      ),
    );
  }

  return {
    excludedPlayerIds,
    setExcludedPlayerIds,
    matchRosterItems,
    matchCheckedKeys,
    handleMatchCheckedChange,
  };
}
