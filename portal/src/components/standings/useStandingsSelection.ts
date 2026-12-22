"use client";

import { useSearchParams } from "next/navigation";
import { useCallback, useState } from "react";
import {
  entryKeyForTeam,
  type StandingsEntry,
} from "@/lib/standings/standingsGroups";

/**
 * Poule affichée : celle de l’équipe du lien (`?clubId=&teamId=`, clic sur une
 * notification) jusqu’à ce qu’on en choisisse une autre, sinon la première.
 */
export function useStandingsSelection(entries: StandingsEntry[]): {
  selected: StandingsEntry | null;
  select: (key: string) => void;
} {
  const searchParams = useSearchParams();
  const clubId = searchParams.get("clubId")?.trim() ?? "";
  const teamId = searchParams.get("teamId")?.trim() ?? "";
  const link = clubId && teamId ? `${clubId}|${teamId}` : null;
  /** Dernier choix manuel, et le lien ouvert à ce moment-là. */
  const [choice, setChoice] = useState<{
    key: string;
    link: string | null;
  } | null>(null);
  const select = useCallback((key: string) => setChoice({ key, link }), [link]);

  const linkedKey =
    link && choice?.link !== link
      ? entryKeyForTeam(entries, clubId, teamId)
      : null;
  const key = linkedKey ?? choice?.key;
  return {
    selected: entries.find((entry) => entry.key === key) ?? entries[0] ?? null,
    select,
  };
}
