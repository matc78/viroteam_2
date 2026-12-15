import { lineupCopy } from "@/lib/copy/lineupCopy";
import { describe, expect, it } from "vitest";
import {
  buildMatchLineupCoachTabs,
  buildSavedLineupTileData,
  initialMatchLineupState,
  matchLineupReducer,
  matchLineupViewedSlots,
  type MatchLineupAction,
  type MatchLineupState,
  type MatchLineupContext,
} from "./matchLineupState";
import { resolveLineupFormation, type LineupFormation } from "./lineupFormations";
import type { LineupEvent } from "./lineupLogic";
import { EMPTY_LINEUP_SLOTS, type LineupSlots, type MatchLineup, type SavedLineup } from "./lineupTypes";

/** Convoqués a, b, c, d : a présent, b peut-être, c sans réponse, d absent. */
const event: LineupEvent = {
  teamMemberIds: ["a", "b", "c", "d"],
  excludedMemberIds: [],
  rsvpByMemberId: { a: "yes", b: "maybe", d: "no" },
};

const ctx: MatchLineupContext = { event, myUid: "coach1", formationSlotCount: null };

function slots(zones: Record<number, string>, extra: Partial<LineupSlots> = {}): LineupSlots {
  return { ...EMPTY_LINEUP_SLOTS, zones, ...extra };
}

function proposal(coachUid: string, extra: Partial<MatchLineup> = {}): MatchLineup {
  return {
    coachUid,
    slots: EMPTY_LINEUP_SLOTS,
    sourceLineupId: null,
    sourceLineupName: null,
    submittedAt: null,
    ...extra,
  };
}

function saved(id: string, name: string, lineupSlots: LineupSlots): SavedLineup {
  return { id, name, nameKey: name.toLowerCase(), slots: lineupSlots, updatedAt: null };
}

function run(
  actions: MatchLineupAction[],
  from: MatchLineupState = initialMatchLineupState(null),
  context: MatchLineupContext = ctx,
): MatchLineupState {
  return actions.reduce((state, action) => matchLineupReducer(state, action, context), from);
}

function football(id: string): LineupFormation {
  const formation = resolveLineupFormation("football", id);
  if (formation === null || formation.id !== id) throw new Error(`formation inconnue : ${id}`);
  return formation;
}

describe("initialMatchLineupState", () => {
  it("sans proposition : compo vide, non modifiée, mon onglet", () => {
    const state = initialMatchLineupState(null);
    expect(state.slots).toEqual(EMPTY_LINEUP_SLOTS);
    expect(state.selectedId).toBeNull();
    expect(state.dirty).toBe(false);
    expect(state.submitting).toBe(false);
    expect(state.viewedCoachUid).toBeNull();
    expect(state.submittedSlots).toBeNull();
    expect(state.notice).toBeNull();
  });

  it("réouverture : ma proposition soumise → slots et source", () => {
    const mine = proposal("coach1", {
      slots: slots({ 4: "a", 3: "b" }, { liberoId: "c" }),
      sourceLineupId: "s1",
      sourceLineupName: "Six de base",
    });
    const state = initialMatchLineupState(mine);
    expect(state.slots).toEqual(mine.slots);
    expect(state.sourceLineupId).toBe("s1");
    expect(state.sourceLineupName).toBe("Six de base");
    expect(state.submittedSlots).toEqual(mine.slots);
    expect(state.dirty).toBe(false);
  });
});

describe("matchLineupReducer — sélection et placement", () => {
  const zone = (n: number) => ({ kind: "zone", zone: n }) as const;

  it("tap banc puis tap zone → placé", () => {
    const selected = run([{ type: "tapPlayer", memberId: "a" }]);
    expect(selected.selectedId).toBe("a");
    const placed = run([{ type: "tapSpot", spot: zone(4) }], selected);
    expect(placed.slots).toEqual(slots({ 4: "a" }));
    expect(placed.selectedId).toBeNull();
    expect(placed.dirty).toBe(true);
  });

  it("tap sur le même joueur → désélection", () => {
    const state = run([
      { type: "tapPlayer", memberId: "a" },
      { type: "tapPlayer", memberId: "a" },
    ]);
    expect(state.selectedId).toBeNull();
  });

  it("tap sur un absent du banc → pas de sélection", () => {
    const state = run([{ type: "tapPlayer", memberId: "d" }]);
    expect(state.selectedId).toBeNull();
    expect(state.slots).toEqual(EMPTY_LINEUP_SLOTS);
  });

  it("tap sur une case sans sélection → rien", () => {
    const initial = initialMatchLineupState(null);
    expect(run([{ type: "tapSpot", spot: zone(1) }], initial)).toBe(initial);
  });

  it("titulaire passé absent : reste en place et reste sélectionnable", () => {
    const placed = run([
      { type: "tapPlayer", memberId: "a" },
      { type: "tapSpot", spot: zone(1) },
    ]);
    const absentA: MatchLineupContext = {
      ...ctx,
      event: { ...event, rsvpByMemberId: { a: "no", b: "maybe" } },
    };
    const state = run([{ type: "tapPlayer", memberId: "a" }], placed, absentA);
    expect(state.slots.zones[1]).toBe("a");
    expect(state.selectedId).toBe("a");
  });

  describe("échanges au tap", () => {
    const placeAB = () =>
      run([
        { type: "tapPlayer", memberId: "a" },
        { type: "tapSpot", spot: zone(4) },
        { type: "tapPlayer", memberId: "b" },
        { type: "tapSpot", spot: zone(3) },
      ]);

    it("titulaire puis autre titulaire → ils échangent leurs places", () => {
      const state = run(
        [
          { type: "tapPlayer", memberId: "a" },
          { type: "tapPlayer", memberId: "b" },
        ],
        placeAB(),
      );
      expect(state.slots).toEqual(slots({ 4: "b", 3: "a" }));
      expect(state.selectedId).toBeNull();
    });

    it("remplaçant puis titulaire → le remplaçant entre, le titulaire sort", () => {
      const state = run(
        [
          { type: "tapPlayer", memberId: "c" },
          { type: "tapPlayer", memberId: "a" },
        ],
        placeAB(),
      );
      expect(state.slots).toEqual(slots({ 4: "c", 3: "b" }));
      expect(state.selectedId).toBeNull();
    });

    it("titulaire puis remplaçant → même échange", () => {
      const state = run(
        [
          { type: "tapPlayer", memberId: "a" },
          { type: "tapPlayer", memberId: "c" },
        ],
        placeAB(),
      );
      expect(state.slots).toEqual(slots({ 4: "c", 3: "b" }));
    });

    it("titulaire puis absent du banc → rien ne bouge", () => {
      const state = run(
        [
          { type: "tapPlayer", memberId: "a" },
          { type: "tapPlayer", memberId: "d" },
        ],
        placeAB(),
      );
      expect(state.slots).toEqual(slots({ 4: "a", 3: "b" }));
      expect(state.selectedId).toBe("a");
    });

    it("remplaçant puis autre remplaçant → la sélection change", () => {
      const state = run([
        { type: "tapPlayer", memberId: "b" },
        { type: "tapPlayer", memberId: "c" },
      ]);
      expect(state.selectedId).toBe("c");
      expect(state.slots).toEqual(EMPTY_LINEUP_SLOTS);
    });

    it("remettre le titulaire sélectionné sur le banc", () => {
      const state = run(
        [{ type: "tapPlayer", memberId: "a" }, { type: "benchSelected" }],
        placeAB(),
      );
      expect(state.slots).toEqual(slots({ 3: "b" }));
      expect(state.selectedId).toBeNull();
      expect(state.dirty).toBe(true);
    });

    it("benchSelected avec un remplaçant sélectionné → sans effet", () => {
      const selected = run([{ type: "tapPlayer", memberId: "c" }]);
      expect(run([{ type: "benchSelected" }], selected)).toBe(selected);
    });
  });

  describe("glisser-déposer", () => {
    it("drop d'un absent du banc sur une case → refusé", () => {
      const initial = initialMatchLineupState(null);
      expect(run([{ type: "drop", memberId: "d", spot: zone(2) }], initial)).toBe(initial);
    });

    it("titulaire déposé sur un remplaçant : échange", () => {
      const state = run([
        { type: "drop", memberId: "a", spot: zone(7) },
        { type: "swapWithStarter", benchMemberId: "c", starterId: "a" },
      ]);
      expect(state.slots).toEqual(slots({ 7: "c" }));
    });

    it("échange refusé avec un absent du banc", () => {
      const state = run([
        { type: "drop", memberId: "a", spot: zone(7) },
        { type: "swapWithStarter", benchMemberId: "d", starterId: "a" },
      ]);
      expect(state.slots).toEqual(slots({ 7: "a" }));
    });

    it("case au-delà de la formation courante → refusée", () => {
      const eight: MatchLineupContext = { ...ctx, formationSlotCount: 8 };
      const initial = initialMatchLineupState(null);
      expect(run([{ type: "drop", memberId: "a", spot: zone(9) }], initial, eight)).toBe(initial);
      expect(run([{ type: "drop", memberId: "a", spot: zone(8) }], initial, eight).slots).toEqual(
        slots({ 8: "a" }),
      );
    });
  });
});

describe("matchLineupReducer — formations et effacement", () => {
  const zone = (n: number) => ({ kind: "zone", zone: n }) as const;

  it("changer de formation garde les numéros de case", () => {
    const state = run([
      { type: "drop", memberId: "a", spot: zone(1) },
      { type: "drop", memberId: "b", spot: zone(10) },
      { type: "setFormation", formation: football("foot11_442") },
    ]);
    expect(state.slots).toEqual(slots({ 1: "a", 10: "b" }, { formationId: "foot11_442" }));
    expect(state.dirty).toBe(true);
    expect(state.notice).toBeNull();
  });

  it("passer au foot à 8 renvoie au banc les cases disparues, avec un message", () => {
    const state = run([
      { type: "drop", memberId: "a", spot: zone(2) },
      { type: "drop", memberId: "b", spot: zone(11) },
      { type: "setFormation", formation: football("foot8_331") },
    ]);
    expect(state.slots).toEqual(slots({ 2: "a" }, { formationId: "foot8_331" }));
    expect(state.notice).toEqual({ kind: "benched", count: 1 });
  });

  it("même formation → sans effet", () => {
    const current = run([{ type: "setFormation", formation: football("foot11_442") }]);
    expect(run([{ type: "setFormation", formation: football("foot11_442") }], current)).toBe(current);
  });

  it("effacer garde la formation, retire la source", () => {
    const loaded = run([
      { type: "loadSaved", lineup: saved("s1", "Base", slots({ 3: "a" }, { formationId: "foot11_352" })) },
    ]);
    const state = run([{ type: "clear" }], loaded);
    expect(state.slots).toEqual(slots({}, { formationId: "foot11_352" }));
    expect(state.sourceLineupId).toBeNull();
    expect(state.sourceLineupName).toBeNull();
    expect(state.dirty).toBe(true);
  });

  it("effacer une compo déjà vide → sans effet", () => {
    const initial = initialMatchLineupState(null);
    expect(run([{ type: "clear" }], initial)).toBe(initial);
  });
});

describe("matchLineupReducer — chargement et reprise", () => {
  it("compo enregistrée contenant un non convoqué → case vidée, source et message", () => {
    const state = run([
      { type: "loadSaved", lineup: saved("s1", "Six de base", slots({ 4: "a", 3: "z" })) },
    ]);
    expect(state.slots).toEqual(slots({ 4: "a" }));
    expect(state.sourceLineupId).toBe("s1");
    expect(state.sourceLineupName).toBe("Six de base");
    expect(state.dirty).toBe(true);
    expect(state.notice).toEqual({ kind: "emptied", count: 1 });
  });

  it("compo enregistrée complète → message « chargée » (0 case vidée)", () => {
    const state = run([{ type: "loadSaved", lineup: saved("s1", "Base", slots({ 4: "a" })) }]);
    expect(state.notice).toEqual({ kind: "emptied", count: 0 });
  });

  it("reprise d'un collègue sans non convoqué → message « chargée » (0 case vidée)", () => {
    const state = run([{ type: "adoptProposal", proposal: proposal("coach2", { slots: slots({ 4: "a" }) }) }]);
    expect(state.notice).toEqual({ kind: "emptied", count: 0 });
  });

  it("partir de la compo d'un collègue : non convoqués écartés, mon onglet, modifiée", () => {
    const viewing = run([{ type: "showCoach", coachUid: "coach2" }]);
    expect(viewing.viewedCoachUid).toBe("coach2");
    const state = run(
      [
        {
          type: "adoptProposal",
          proposal: proposal("coach2", {
            slots: slots({ 4: "a", 3: "z" }, { liberoId: "c" }),
            sourceLineupId: "s2",
            sourceLineupName: "Bloc haut",
          }),
        },
      ],
      viewing,
    );
    expect(state.slots).toEqual(slots({ 4: "a" }, { liberoId: "c" }));
    expect(state.viewedCoachUid).toBeNull();
    expect(state.dirty).toBe(true);
    expect(state.sourceLineupId).toBe("s2");
    expect(state.sourceLineupName).toBe("Bloc haut");
    expect(state.notice).toEqual({ kind: "emptied", count: 1 });
    expect(state.submittedSlots).toBeNull();
  });

  it("dismissNotice efface le message", () => {
    const loaded = run([{ type: "loadSaved", lineup: saved("s1", "Base", slots({ 1: "z" })) }]);
    expect(run([{ type: "dismissNotice" }], loaded).notice).toBeNull();
  });
});

describe("matchLineupReducer — onglets des coachs", () => {
  it("onglet d'un collègue puis retour : ma compo est intacte", () => {
    const editing = run([
      { type: "tapPlayer", memberId: "a" },
      { type: "tapSpot", spot: { kind: "zone", zone: 4 } },
      { type: "tapPlayer", memberId: "b" },
    ]);
    const viewing = run([{ type: "showCoach", coachUid: "coach2" }], editing);
    expect(viewing.viewedCoachUid).toBe("coach2");
    expect(viewing.selectedId).toBeNull();
    const back = run([{ type: "showCoach", coachUid: "coach1" }], viewing);
    expect(back.viewedCoachUid).toBeNull();
    expect(back.slots).toEqual(slots({ 4: "a" }));
    expect(back.dirty).toBe(true);
  });
});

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
