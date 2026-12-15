import { lineupCopy } from "@/lib/copy/lineupCopy";
import { describe, expect, it } from "vitest";
import {
  buildMatchLineupCoachTabs,
  buildSavedLineupTileData,
  matchLineupViewedSlots,
} from "./matchLineupState";
import { EMPTY_LINEUP_SLOTS, type LineupSlots, type MatchLineup } from "./lineupTypes";
import { event, proposal, run, saved, slots } from "./matchLineupStateFixtures";

describe("matchLineupReducer — propositions et soumission", () => {
  it("proposalsChanged avec dirty === true ne modifie pas slots", () => {
    const editing = run([{ type: "drop", memberId: "a", spot: { kind: "zone", zone: 4 } }]);
    const state = run(
      [
        {
          type: "proposalsChanged",
          proposals: [proposal("coach1", { slots: slots({ 1: "b" }), sourceLineupName: "Ancienne" })],
        },
      ],
      editing,
    );
    expect(state.slots).toEqual(slots({ 4: "a" }));
    expect(state.sourceLineupName).toBeNull();
    expect(state.dirty).toBe(true);
    expect(state.submittedSlots).toEqual(slots({ 1: "b" }));
  });

  it("1ʳᵉ arrivée de ma proposition sur une compo non modifiée → restaurée", () => {
    const mine = proposal("coach1", { slots: slots({ 1: "b" }), sourceLineupId: "s1", sourceLineupName: "Base" });
    const state = run([{ type: "proposalsChanged", proposals: [proposal("coach2"), mine] }]);
    expect(state.slots).toEqual(mine.slots);
    expect(state.sourceLineupName).toBe("Base");
    expect(state.submittedSlots).toEqual(mine.slots);
    expect(state.dirty).toBe(false);
  });

  it("les propositions des collègues ne touchent pas à ma compo", () => {
    const state = run([
      { type: "proposalsChanged", proposals: [proposal("coach2", { slots: slots({ 1: "b" }) })] },
    ]);
    expect(state.slots).toEqual(EMPTY_LINEUP_SLOTS);
    expect(state.dirty).toBe(false);
    expect(state.submittedSlots).toBeNull();
  });

  it("soumission : en cours, puis réussie → non modifiée et slots soumis mémorisés", () => {
    const editing = run([{ type: "drop", memberId: "a", spot: { kind: "zone", zone: 4 } }]);
    const started = run([{ type: "submitStarted" }], editing);
    expect(started.submitting).toBe(true);
    const done = run([{ type: "submitSucceeded", slots: started.slots }], started);
    expect(done.submitting).toBe(false);
    expect(done.dirty).toBe(false);
    expect(done.submittedSlots).toEqual(slots({ 4: "a" }));
  });

  it("soumission d'une compo vide (0 joueur) → soumise", () => {
    const done = run([{ type: "submitStarted" }, { type: "submitSucceeded", slots: EMPTY_LINEUP_SLOTS }]);
    expect(done.submittedSlots).toEqual(EMPTY_LINEUP_SLOTS);
    expect(done.dirty).toBe(false);
  });

  it("soumission échouée → plus en cours, toujours modifiée", () => {
    const editing = run([{ type: "drop", memberId: "a", spot: { kind: "zone", zone: 4 } }]);
    const failed = run([{ type: "submitStarted" }, { type: "submitFailed" }], editing);
    expect(failed.submitting).toBe(false);
    expect(failed.dirty).toBe(true);
    expect(failed.submittedSlots).toBeNull();
  });

  it("modification pendant l'écriture → reste modifiée après la réussite", () => {
    const editing = run([{ type: "drop", memberId: "a", spot: { kind: "zone", zone: 4 } }]);
    const started = run([{ type: "submitStarted" }], editing);
    const written = started.slots;
    const changed = run([{ type: "drop", memberId: "b", spot: { kind: "zone", zone: 3 } }], started);
    const done = run([{ type: "submitSucceeded", slots: written }], changed);
    expect(done.dirty).toBe(true);
    expect(done.submitting).toBe(false);
    expect(done.submittedSlots).toEqual(slots({ 4: "a" }));
    expect(done.slots).toEqual(slots({ 4: "a", 3: "b" }));
  });

  it("partir d'un collègue puis soumettre ces slots → non modifiée", () => {
    const adopted = run([
      { type: "adoptProposal", proposal: proposal("coach2", { slots: slots({ 4: "a", 3: "z" }) }) },
    ]);
    const done = run([{ type: "submitStarted" }, { type: "submitSucceeded", slots: adopted.slots }], adopted);
    expect(done.dirty).toBe(false);
    expect(done.submittedSlots).toEqual(slots({ 4: "a" }));
  });

  it("effacer puis soumettre → non modifiée", () => {
    const placed = run([{ type: "drop", memberId: "a", spot: { kind: "zone", zone: 4 } }]);
    const cleared = run([{ type: "clear" }], placed);
    const done = run([{ type: "submitStarted" }, { type: "submitSucceeded", slots: cleared.slots }], cleared);
    expect(done.dirty).toBe(false);
    expect(done.submittedSlots).toEqual(EMPTY_LINEUP_SLOTS);
  });

  it("ré-émission des propositions après soumission → état inchangé", () => {
    const editing = run([{ type: "drop", memberId: "a", spot: { kind: "zone", zone: 4 } }]);
    const done = run([{ type: "submitStarted" }, { type: "submitSucceeded", slots: editing.slots }], editing);
    const state = run(
      [
        {
          type: "proposalsChanged",
          proposals: [proposal("coach1", { slots: slots({ 1: "b" }), sourceLineupName: "Autre" })],
        },
      ],
      done,
    );
    expect(state.slots).toEqual(slots({ 4: "a" }));
    expect(state.dirty).toBe(false);
    expect(state.sourceLineupName).toBeNull();
  });
});

describe("buildMatchLineupCoachTabs", () => {
  const coaches = [
    { uid: "c2", firstName: "Zoé" },
    { uid: "me", firstName: "Matia" },
    { uid: "c3", firstName: "Bruno" },
  ];

  it("moi d'abord (« Toi »), collègues par prénom", () => {
    const tabs = buildMatchLineupCoachTabs({ coaches, myUid: "me", proposals: [] });
    expect(tabs.map((tab) => tab.label)).toEqual([lineupCopy.myTabLabel, "Bruno", "Zoé"]);
    expect(tabs[0].isMe).toBe(true);
    expect(tabs.slice(1).every((tab) => !tab.isMe)).toBe(true);
  });

  it("rattache chaque proposition à son coach, ignore un ancien coach", () => {
    const mine = proposal("me");
    const bruno = proposal("c3");
    const tabs = buildMatchLineupCoachTabs({
      coaches,
      myUid: "me",
      proposals: [mine, bruno, proposal("gone")],
    });
    expect(tabs.map((tab) => tab.proposal)).toEqual([mine, bruno, null]);
    expect(tabs.some((tab) => tab.coachUid === "gone")).toBe(false);
  });

  it("mon onglet existe même si je ne suis pas parmi les coachs", () => {
    const tabs = buildMatchLineupCoachTabs({
      coaches: [{ uid: "c2", firstName: "Zoé" }],
      myUid: "me",
      proposals: [],
    });
    expect(tabs.map((tab) => tab.coachUid)).toEqual(["me", "c2"]);
  });

  it("seul coach → aucun onglet", () => {
    expect(
      buildMatchLineupCoachTabs({ coaches: [{ uid: "me", firstName: "Matia" }], myUid: "me", proposals: [] }),
    ).toEqual([]);
    expect(buildMatchLineupCoachTabs({ coaches: [], myUid: "me", proposals: [] })).toEqual([]);
  });

  it("un coach en double n'a qu'un onglet", () => {
    const tabs = buildMatchLineupCoachTabs({
      coaches: [...coaches, { uid: "c2", firstName: "Zoé" }],
      myUid: "me",
      proposals: [],
    });
    expect(tabs.map((tab) => tab.coachUid)).toEqual(["me", "c3", "c2"]);
  });
});

describe("buildSavedLineupTileData", () => {
  const lineup = saved("s1", "Base", slots({ 1: "a", 2: "b", 3: "d", 4: "z" }, { formationId: "foot8_331" }));

  it("compteurs face au match courant", () => {
    const tile = buildSavedLineupTileData(lineup, event, "football");
    expect(tile.lineup).toBe(lineup);
    expect(tile.warnings).toEqual({ unavailable: 2, unconfirmed: 1 });
  });

  it("formation résolue hors volley, null au volley ou sans sport", () => {
    expect(buildSavedLineupTileData(lineup, event, "football").formation?.id).toBe("foot8_331");
    expect(buildSavedLineupTileData(lineup, event, "volleyball").formation).toBeNull();
    expect(buildSavedLineupTileData(lineup, event, null).formation).toBeNull();
  });
});

describe("matchLineupViewedSlots", () => {
  const colleagueSlots: LineupSlots = { zones: { 1: "x" }, liberoId: null, formationId: null };
  const tabs = [
    { coachUid: "me", label: "Toi", isMe: true, proposal: null },
    { coachUid: "c2", label: "Zoé", isMe: false, proposal: { slots: colleagueSlots } as MatchLineup },
    { coachUid: "c3", label: "Bruno", isMe: false, proposal: null },
  ];
  const mine: LineupSlots = { zones: { 2: "y" }, liberoId: null, formationId: null };

  it("montre mon brouillon sans onglet quand je me regarde", () => {
    expect(matchLineupViewedSlots({ viewedCoachUid: null, slots: mine }, tabs)).toEqual({
      viewedTab: null,
      shownSlots: mine,
    });
  });

  it("montre la proposition d'un collègue, ou rien s'il n'a pas soumis", () => {
    expect(matchLineupViewedSlots({ viewedCoachUid: "c2", slots: mine }, tabs).shownSlots).toBe(colleagueSlots);
    const pending = matchLineupViewedSlots({ viewedCoachUid: "c3", slots: mine }, tabs);
    expect(pending.viewedTab?.label).toBe("Bruno");
    expect(pending.shownSlots).toBeNull();
    expect(matchLineupViewedSlots({ viewedCoachUid: "inconnu", slots: mine }, tabs)).toEqual({
      viewedTab: null,
      shownSlots: null,
    });
  });
});
