import type { ClubEventView } from "@/lib/firebase/eventService";
import { lineupSportFor } from "@/lib/lineup/lineupFormations";

/**
 * Compo de match ouvrable : match d'une seule équipe (jamais « tout le
 * club »), que j'entraîne, dans un sport géré par la compo.
 */
export function canOpenMatchLineup(
  event: Pick<ClubEventView, "type" | "teamIds" | "allTeams">,
  coachTeamIds: ReadonlySet<string>,
  clubSport: string | null | undefined,
): boolean {
  return (
    event.type === "match" &&
    !event.allTeams &&
    event.teamIds.length === 1 &&
    coachTeamIds.has(event.teamIds[0]) &&
    lineupSportFor(clubSport) !== null
  );
}

/** Lien vers l'écran de compo d'un match pour une équipe. */
export function matchLineupHref(eventId: string, teamId: string): string {
  return `/lineup?event=${encodeURIComponent(eventId)}&team=${encodeURIComponent(teamId)}`;
}
