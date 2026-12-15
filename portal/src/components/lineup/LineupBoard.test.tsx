import { readdirSync, readFileSync } from "node:fs";
import { createElement } from "react";
import { renderToStaticMarkup } from "react-dom/server";
import { describe, expect, it } from "vitest";
import { lineupCopy } from "@/lib/copy/lineupCopy";
import {
  lineupBenchPlayerLabel,
  lineupBoardDescription,
  lineupCoachTabLabel,
  lineupCoachTabState,
  lineupPlayerName,
  lineupSlotLabel,
} from "@/lib/lineup/lineupA11y";
import { positionOf, resolveLineupFormation, type LineupFormation, type LineupSport } from "@/lib/lineup/lineupFormations";
import type { LineupEvent } from "@/lib/lineup/lineupLogic";
import { EMPTY_LINEUP_SLOTS, type LineupSlots, type MatchLineup } from "@/lib/lineup/lineupTypes";
import {
  initialMatchLineupState,
  type MatchLineupCoachTab,
  type MatchLineupState,
} from "@/lib/lineup/matchLineupState";
import { LineupBoard, type LineupBoardPlayer } from "./LineupBoard";
import {
  LINEUP_DRAG_RESET_EVENTS,
  lineupDragShouldReset,
  lineupDropAction,
  parseLineupDropTarget,
} from "./useLineupDrag";

/** Convoqués a, b, c, d : a présent, b peut-être, c sans réponse, d absent. */
const event: LineupEvent = {
  teamMemberIds: ["a", "b", "c", "d"],
  excludedMemberIds: [],
  rsvpByMemberId: { a: "yes", b: "maybe", d: "no" },
};

const players: Record<string, LineupBoardPlayer> = {
  a: { initials: "JD", firstName: "Jean", lastName: "Dupont", fullName: "Jean Dupont" },
  b: { initials: "LM", firstName: "Léa", lastName: "Martin", fullName: "Léa Martin" },
  c: { initials: "TB", firstName: "Tom", lastName: "Bernard", fullName: "Tom Bernard" },
  d: { initials: "SP", firstName: "Sam", lastName: "Petit", fullName: "Sam Petit" },
};

function slots(zones: Record<number, string>, extra: Partial<LineupSlots> = {}): LineupSlots {
  return { ...EMPTY_LINEUP_SLOTS, zones, ...extra };
}

function proposal(coachUid: string, proposalSlots: LineupSlots): MatchLineup {
  return { coachUid, slots: proposalSlots, sourceLineupId: null, sourceLineupName: null, submittedAt: null };
}

function formation(sport: LineupSport, id?: string): LineupFormation {
  const resolved = resolveLineupFormation(sport, id);
  if (resolved === null) throw new Error(`pas de formation pour ${sport}`);
  return resolved;
}

function render(input: {
  sport: LineupSport;
  state?: MatchLineupState;
  tabs?: MatchLineupCoachTab[];
}): string {
  return renderToStaticMarkup(
    createElement(LineupBoard, {
      sport: input.sport,
      event,
      players,
      state: input.state ?? initialMatchLineupState(null),
      dispatch: () => {},
      tabs: input.tabs ?? [],
    }),
  );
}

/** Boutons de case (`data-lineup-slot`) du balisage. */
function slotButtons(html: string): string[] {
  return html.match(/<button[^>]*data-lineup-slot[^>]*>/g) ?? [];
}

describe("lineupSlotLabel (mêmes libellés que l'app)", () => {
  it("zone vide puis occupée", () => {
    expect(lineupSlotLabel({ spot: { kind: "zone", zone: 4 }, position: null, playerName: null })).toBe(
      "Zone 4, vide",
    );
    expect(
      lineupSlotLabel({ spot: { kind: "zone", zone: 4 }, position: null, playerName: "Jean Dupont" }),
    ).toBe("Zone 4 : Jean Dupont");
  });

  it("case libéro vide puis occupée", () => {
    expect(lineupSlotLabel({ spot: { kind: "libero" }, position: null, playerName: null })).toBe("Libéro, vide");
    expect(lineupSlotLabel({ spot: { kind: "libero" }, position: null, playerName: "Léa" })).toBe("Libéro : Léa");
  });

  it("poste d'une formation : nom complet, numéro au rugby", () => {
    const foot = formation("football", "foot11_433");
    const striker = foot.positions.find((position) => position.role === "striker")!;
    expect(
      lineupSlotLabel({ spot: { kind: "zone", zone: striker.slot }, position: striker, playerName: null }),
    ).toBe("Buteur, vide");
    const flyHalf = positionOf(formation("rugby", "rugby15"), 10)!;
    expect(lineupSlotLabel({ spot: { kind: "zone", zone: 10 }, position: flyHalf, playerName: "Tom" })).toBe(
      "10, Demi d’ouverture : Tom",
    );
  });
});

describe("lineupPlayerName", () => {
  it("nom complet, sinon prénom, sinon initiales, « ? » si inconnu", () => {
    expect(lineupPlayerName(players.a)).toBe("Jean Dupont");
    expect(lineupPlayerName({ ...players.a, fullName: "" })).toBe("Jean");
    expect(lineupPlayerName({ ...players.a, fullName: "", firstName: "" })).toBe("JD");
    expect(lineupPlayerName(undefined)).toBe(lineupCopy.unknownMemberInitial);
  });
});

describe("lineupBenchPlayerLabel", () => {
  it("« Prénom Nom, statut » comme la tuile du banc de l'app", () => {
    expect(lineupBenchPlayerLabel("Jean Dupont", "maybe")).toBe("Jean Dupont, Peut-être");
    expect(lineupBenchPlayerLabel("Sam Petit", "absent")).toBe("Sam Petit, Absent");
    expect(lineupBenchPlayerLabel("Tom", "unanswered")).toBe("Tom, Sans réponse");
  });
});

describe("onglets des coachs", () => {
  const mine: MatchLineupCoachTab = { coachUid: "me", label: "Toi", isMe: true, proposal: null };
  const julie: MatchLineupCoachTab = {
    coachUid: "julie",
    label: "Julie",
    isMe: false,
    proposal: proposal("julie", EMPTY_LINEUP_SLOTS),
  };

  it("modifiée prime sur soumise pour mon onglet seulement", () => {
    expect(lineupCoachTabState({ ...mine, proposal: julie.proposal }, true)).toBe("modified");
    expect(lineupCoachTabState(mine, false)).toBe("notSubmitted");
    expect(lineupCoachTabState(julie, true)).toBe("submitted");
  });

  it("libellé accessible « Julie, soumise »", () => {
    expect(lineupCoachTabLabel(julie, false)).toBe("Julie, soumise");
    expect(lineupCoachTabLabel(mine, true)).toBe("Toi, modifiée depuis ta soumission");
    expect(lineupCoachTabLabel(mine, false)).toBe("Toi, pas encore soumise");
  });
});

describe("lineupBoardDescription", () => {
  it("volley : cases remplies sur 6 et libéro", () => {
    expect(lineupBoardDescription({ formation: null, slots: slots({ 1: "a", 2: "b" }, { liberoId: "c" }) })).toBe(
      "Compo, 2/6 (+ libéro)",
    );
  });

  it("formation : libellé et cases remplies, libéro ignoré", () => {
    expect(
      lineupBoardDescription({
        formation: formation("football", "foot11_433"),
        slots: slots({ 1: "a", 12: "b" }, { liberoId: "c" }),
      }),
    ).toBe("Compo, Formation 4-3-3, 1/11");
  });
});

describe("parseLineupDropTarget / lineupDropAction", () => {
  it("lit les cibles de dépôt du balisage", () => {
    expect(parseLineupDropTarget("zone:3")).toEqual({ kind: "spot", spot: { kind: "zone", zone: 3 } });
    expect(parseLineupDropTarget("libero")).toEqual({ kind: "spot", spot: { kind: "libero" } });
    expect(parseLineupDropTarget("bench")).toEqual({ kind: "spot", spot: { kind: "bench" } });
    expect(parseLineupDropTarget("player:b")).toEqual({ kind: "benchPlayer", memberId: "b" });
    expect(parseLineupDropTarget("zone:x")).toBeNull();
    expect(parseLineupDropTarget(null)).toBeNull();
  });

  const placed = slots({ 1: "a", 2: "c" });

  it("dépôt sur une case → drop, sauf sur sa propre case", () => {
    expect(lineupDropAction(placed, "b", { kind: "spot", spot: { kind: "zone", zone: 1 } })).toEqual({
      type: "drop",
      memberId: "b",
      spot: { kind: "zone", zone: 1 },
    });
    expect(lineupDropAction(placed, "a", { kind: "spot", spot: { kind: "zone", zone: 1 } })).toBeNull();
  });

  it("dépôt sur le banc : seulement pour un titulaire", () => {
    expect(lineupDropAction(placed, "a", { kind: "spot", spot: { kind: "bench" } })).toEqual({
      type: "drop",
      memberId: "a",
      spot: { kind: "bench" },
    });
    expect(lineupDropAction(placed, "b", { kind: "spot", spot: { kind: "bench" } })).toBeNull();
  });

  it("glisser remis à zéro par Échap, relâchement, annulation ou capture perdue", () => {
    expect(lineupDragShouldReset({ type: "keydown", key: "Escape" })).toBe(true);
    expect(lineupDragShouldReset({ type: "keydown", key: "Enter" })).toBe(false);
    expect(lineupDragShouldReset({ type: "pointerup" })).toBe(true);
    expect(lineupDragShouldReset({ type: "pointercancel" })).toBe(true);
    expect(lineupDragShouldReset({ type: "lostpointercapture" })).toBe(true);
    expect(lineupDragShouldReset({ type: "pointermove" })).toBe(false);
    for (const type of LINEUP_DRAG_RESET_EVENTS) {
      expect(lineupDragShouldReset({ type, key: "Escape" })).toBe(true);
    }
  });

  it("titulaire déposé sur un remplaçant → échange ; remplaçant sur remplaçant → rien", () => {
    expect(lineupDropAction(placed, "a", { kind: "benchPlayer", memberId: "b" })).toEqual({
      type: "swapWithStarter",
      benchMemberId: "b",
      starterId: "a",
    });
    expect(lineupDropAction(placed, "b", { kind: "benchPlayer", memberId: "d" })).toBeNull();
  });
});

describe("LineupBoard (rendu statique)", () => {
  it("mon onglet volley : chaque case est un bouton, libellés de l'app", () => {
    const html = render({ sport: "volleyball", state: { ...initialMatchLineupState(null), slots: slots({ 4: "a" }) } });
    const buttons = slotButtons(html);
    expect(buttons).toHaveLength(7);
    for (const button of buttons) expect(button).toContain('type="button"');
    expect(html).toContain('aria-label="Zone 4 : Jean Dupont"');
    expect(html).toContain('aria-label="Zone 3, vide"');
    expect(html).toContain('aria-label="Libéro, vide"');
  });

  it("mon onglet : banc « Disponibles » avec les convoqués non placés", () => {
    const html = render({ sport: "volleyball", state: { ...initialMatchLineupState(null), slots: slots({ 4: "a" }) } });
    expect(html).toContain(lineupCopy.benchTitle);
    expect(html).toContain('aria-label="Léa Martin, Peut-être"');
    expect(html).toContain('aria-label="Sam Petit, Absent"');
    expect(html).not.toContain('aria-label="Jean Dupont, Présent"');
    expect(html).toContain(lineupCopy.absentBadge);
  });

  it("« Au banc » seulement quand un titulaire est sélectionné", () => {
    const base = { ...initialMatchLineupState(null), slots: slots({ 4: "a" }) };
    expect(render({ sport: "volleyball", state: base })).not.toContain(lineupCopy.benchSelectedAction);
    expect(render({ sport: "volleyball", state: { ...base, selectedId: "b" } })).not.toContain(
      lineupCopy.benchSelectedAction,
    );
    expect(render({ sport: "volleyball", state: { ...base, selectedId: "a" } })).toContain(
      lineupCopy.benchSelectedAction,
    );
  });

  it("foot : un bouton par poste, poste abrégé ; rugby : numéro à la place du poste", () => {
    const foot = render({ sport: "football" });
    expect(slotButtons(foot)).toHaveLength(11);
    expect(foot).toContain('aria-label="Buteur, vide"');
    expect(foot).not.toContain('aria-label="Libéro, vide"');
    const rugby = render({ sport: "rugby" });
    expect(slotButtons(rugby)).toHaveLength(15);
    expect(rugby).toContain('aria-label="10, Demi d’ouverture, vide"');
    expect(rugby).toContain(">10<");
  });

  it("pas d'onglets avec un seul coach ; onglets et marques dès deux", () => {
    expect(render({ sport: "volleyball" })).not.toContain('role="tab"');
    const html = render({
      sport: "volleyball",
      state: { ...initialMatchLineupState(null), dirty: true },
      tabs: [
        { coachUid: "me", label: "Toi", isMe: true, proposal: null },
        { coachUid: "julie", label: "Julie", isMe: false, proposal: proposal("julie", EMPTY_LINEUP_SLOTS) },
      ],
    });
    expect(html.match(/role="tab"/g)).toHaveLength(2);
    expect(html).toContain('aria-label="Toi, modifiée depuis ta soumission"');
    expect(html).toContain('aria-label="Julie, soumise"');
    expect(html).toContain('data-mark="modified"');
    expect(html).toContain('data-mark="submitted"');
  });

  it("onglet d'un collègue : lecture seule, aucun bouton de case ni banc", () => {
    const html = render({
      sport: "volleyball",
      state: { ...initialMatchLineupState(null), viewedCoachUid: "julie", slots: slots({ 1: "c" }) },
      tabs: [
        { coachUid: "me", label: "Toi", isMe: true, proposal: null },
        { coachUid: "julie", label: "Julie", isMe: false, proposal: proposal("julie", slots({ 4: "a" })) },
      ],
    });
    expect(slotButtons(html)).toHaveLength(0);
    expect(html).toContain('aria-label="Zone 4 : Jean Dupont"');
    expect(html).not.toContain('aria-label="Zone 1 : Tom Bernard"');
    expect(html).not.toContain(lineupCopy.benchTitle);
    expect(html).not.toContain("data-lineup-drop");
  });

  it("onglet d'un collègue sans proposition : « Pas encore soumise »", () => {
    const html = render({
      sport: "football",
      state: { ...initialMatchLineupState(null), viewedCoachUid: "julie" },
      tabs: [
        { coachUid: "me", label: "Toi", isMe: true, proposal: null },
        { coachUid: "julie", label: "Julie", isMe: false, proposal: null },
      ],
    });
    expect(html).toContain(lineupCopy.notSubmittedTitle);
    expect(html).toContain(lineupCopy.notSubmittedHint("Julie"));
    expect(slotButtons(html)).toHaveLength(0);
  });

  it("pastille de formation cliquable : cible tactile de 44 px", () => {
    const css = readFileSync(new URL("./LineupBoard.module.css", import.meta.url), "utf8");
    const block = /button\.formationPill\s*\{([^}]*)\}/.exec(css)?.[1] ?? "";
    expect(block).toMatch(/min-height:\s*2\.75rem/);
  });

  it("chaque sélecteur des modules CSS de la compo contient une classe locale (CSS Modules « pur »)", () => {
    const dirs = [new URL("./", import.meta.url), new URL("../../app/(dashboard)/lineup/", import.meta.url)];
    const impure: string[] = [];
    for (const dir of dirs) {
      for (const name of readdirSync(dir).filter((file) => file.endsWith(".module.css"))) {
        const css = readFileSync(new URL(name, dir), "utf8").replace(/\/\*[\s\S]*?\*\//g, "");
        for (const match of css.matchAll(/([^{};]+)\{/g)) {
          const prelude = match[1].trim();
          if (prelude.startsWith("@") || /^(from|to|\d+%)$/.test(prelude)) continue;
          for (const selector of prelude.split(",")) {
            if (!/\.[A-Za-z_]/.test(selector)) impure.push(`${name} : ${selector.trim()}`);
          }
        }
      }
    }
    expect(impure).toEqual([]);
  });

  it("aucune couleur hexadécimale dans les modules CSS du plateau", () => {
    const dir = new URL("./", import.meta.url);
    const cssFiles = readdirSync(dir).filter((name) => name.endsWith(".module.css"));
    expect(cssFiles.length).toBeGreaterThan(1);
    for (const name of cssFiles) {
      expect(readFileSync(new URL(name, dir), "utf8")).not.toMatch(/#[0-9a-f]{3,6}\b/i);
    }
  });
});

describe("gomme sous le terrain", () => {
  function renderWithClear(state: MatchLineupState, sport: LineupSport = "football"): string {
    return renderToStaticMarkup(
      createElement(LineupBoard, { sport, event, players, state, dispatch: () => {}, tabs: [], onClear: () => {} }),
    );
  }

  it("absente tant qu'aucun titulaire n'est placé", () => {
    expect(renderWithClear(initialMatchLineupState(null))).not.toContain(lineupCopy.clearTooltip);
  });

  it("visible dès un titulaire placé", () => {
    const state = { ...initialMatchLineupState(null), slots: slots({ 1: "a" }) };
    expect(renderWithClear(state)).toContain(lineupCopy.clearTooltip);
  });

  it("volley : le libéro seul ne fait pas apparaître la gomme", () => {
    const state = { ...initialMatchLineupState(null), slots: slots({}, { liberoId: "a" }) };
    expect(renderWithClear(state, "volleyball")).not.toContain(lineupCopy.clearTooltip);
  });
});
