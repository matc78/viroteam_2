/**
 * Libellés accessibles du plateau de compo (miroir des `Semantics` de
 * `lineup_court.dart`, `lineup_pitch.dart`, `lineup_bench_player_tile.dart`
 * et `lineup_coach_tabs.dart`). Fonctions pures : les composants ne font que
 * les afficher.
 */
import { lineupCopy } from "@/lib/copy/lineupCopy";
import { formationLabel, formationSlotCount, type LineupFormation, type LineupPosition } from "./lineupFormations";
import type { LineupPlayerStatus, LineupSpot } from "./lineupLogic";
import type { LineupSlots } from "./lineupTypes";
import type { MatchLineupCoachTab } from "./matchLineupState";

/** Noms d'un joueur utiles aux libellés (sous-ensemble des infos du plateau). */
export type LineupNamedPlayer = { initials: string; firstName: string; fullName: string };

/** État affiché sur un onglet de coach (coche, rond gris, point orange). */
export type LineupCoachTabState = "submitted" | "notSubmitted" | "modified";

/**
 * Nom lu pour un occupant : nom complet, sinon prénom, sinon initiales ;
 * « ? » pour un membre inconnu (sorti, fiche absente).
 */
export function lineupPlayerName(player: LineupNamedPlayer | undefined): string {
  if (player === undefined) return lineupCopy.unknownMemberInitial;
  if (player.fullName !== "") return player.fullName;
  if (player.firstName !== "") return player.firstName;
  return player.initials;
}

/**
 * Libellé accessible d'une case : poste de la formation (`position`), zone
 * de volley (`position` nul) ou libéro ; `playerName` nul = case vide.
 */
export function lineupSlotLabel(input: {
  spot: LineupSpot;
  position: LineupPosition | null;
  playerName: string | null;
}): string {
  const { spot, position, playerName } = input;
  switch (spot.kind) {
    case "libero":
      return lineupCopy.liberoSpotSemantics(playerName);
    case "zone":
      return position === null
        ? lineupCopy.zoneSpotSemantics(spot.zone, playerName)
        : lineupCopy.positionSpotSemantics(position, playerName);
    case "bench":
      return lineupCopy.benchTitle;
  }
}

/** Libellé du statut d'un joueur (lecteur d'écran du banc). */
export function lineupStatusLabel(status: LineupPlayerStatus): string {
  switch (status) {
    case "present":
      return lineupCopy.statusPresent;
    case "maybe":
      return lineupCopy.statusMaybe;
    case "unanswered":
      return lineupCopy.statusUnanswered;
    case "absent":
      return lineupCopy.absentBadge;
    case "notConvoked":
      return lineupCopy.statusNotConvoked;
  }
}

/** Libellé accessible d'une tuile du banc (`Prénom Nom, statut`). */
export function lineupBenchPlayerLabel(fullName: string, status: LineupPlayerStatus): string {
  return lineupCopy.benchPlayerSemantics(fullName, lineupStatusLabel(status));
}

/** État d'un onglet : mon brouillon modifié prime sur « soumise ». */
export function lineupCoachTabState(tab: MatchLineupCoachTab, myDraftDirty: boolean): LineupCoachTabState {
  if (tab.isMe && myDraftDirty) return "modified";
  return tab.proposal === null ? "notSubmitted" : "submitted";
}

/** Libellé accessible d'un onglet de coach (`Julie, soumise`). */
export function lineupCoachTabLabel(tab: MatchLineupCoachTab, myDraftDirty: boolean): string {
  const state = lineupCoachTabState(tab, myDraftDirty);
  const stateLabel =
    state === "submitted"
      ? lineupCopy.tabSubmitted
      : state === "modified"
        ? lineupCopy.tabModified
        : lineupCopy.tabNotSubmitted;
  return lineupCopy.coachTabSemantics(tab.label, stateLabel);
}

/**
 * Description du terrain pour le lecteur d'écran : titre, formation (hors
 * volley) et cases remplies (`Compo, Formation 4-3-3, 9/11`). Le libéro ne
 * compte qu'au volley (`formation` nulle).
 */
export function lineupBoardDescription(input: { formation: LineupFormation | null; slots: LineupSlots }): string {
  const { formation, slots } = input;
  if (formation === null) {
    const filled = Object.keys(slots.zones).length;
    return [lineupCopy.title, lineupCopy.filledBadge(filled, slots.liberoId !== null)].join(", ");
  }
  const total = formationSlotCount(formation);
  const filled = Object.keys(slots.zones).filter((zone) => Number(zone) <= total).length;
  return [
    lineupCopy.title,
    lineupCopy.formationSemantics(formationLabel(formation)),
    lineupCopy.filledBadge(filled, false, total),
  ].join(", ");
}
