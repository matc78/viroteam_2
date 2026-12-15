/** Données et raccourcis partagés par les tests de `matchLineupState`. */
import {
  initialMatchLineupState,
  matchLineupReducer,
  type MatchLineupAction,
  type MatchLineupContext,
  type MatchLineupState,
} from "./matchLineupState";
import { resolveLineupFormation, type LineupFormation } from "./lineupFormations";
import type { LineupEvent } from "./lineupLogic";
import { EMPTY_LINEUP_SLOTS, type LineupSlots, type MatchLineup, type SavedLineup } from "./lineupTypes";

/** Convoqués a, b, c, d : a présent, b peut-être, c sans réponse, d absent. */
export const event: LineupEvent = {
  teamMemberIds: ["a", "b", "c", "d"],
  excludedMemberIds: [],
  rsvpByMemberId: { a: "yes", b: "maybe", d: "no" },
};

export const ctx: MatchLineupContext = { event, myUid: "coach1", formationSlotCount: null };

export function slots(zones: Record<number, string>, extra: Partial<LineupSlots> = {}): LineupSlots {
  return { ...EMPTY_LINEUP_SLOTS, zones, ...extra };
}

export function proposal(coachUid: string, extra: Partial<MatchLineup> = {}): MatchLineup {
  return {
    coachUid,
    slots: EMPTY_LINEUP_SLOTS,
    sourceLineupId: null,
    sourceLineupName: null,
    submittedAt: null,
    ...extra,
  };
}

export function saved(id: string, name: string, lineupSlots: LineupSlots): SavedLineup {
  return { id, name, nameKey: name.toLowerCase(), slots: lineupSlots, updatedAt: null };
}

export function run(
  actions: MatchLineupAction[],
  from: MatchLineupState = initialMatchLineupState(null),
  context: MatchLineupContext = ctx,
): MatchLineupState {
  return actions.reduce((state, action) => matchLineupReducer(state, action, context), from);
}

export function football(id: string): LineupFormation {
  const formation = resolveLineupFormation("football", id);
  if (formation === null || formation.id !== id) throw new Error(`formation inconnue : ${id}`);
  return formation;
}
