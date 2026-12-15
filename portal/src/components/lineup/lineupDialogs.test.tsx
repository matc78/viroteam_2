import { createElement } from "react";
import { renderToStaticMarkup } from "react-dom/server";
import { describe, expect, it } from "vitest";
import { lineupCopy } from "@/lib/copy/lineupCopy";
import { lineupFormationsFor } from "@/lib/lineup/lineupFormations";
import {
  LINEUP_NAME_MAX_LENGTH,
  LINEUP_SKIP_CLEAR_CONFIRM_KEY,
  findLineupByName,
  isValidLineupName,
  savedLineupFilledLabel,
  savedLineupWarningLabels,
  setSkipClearConfirm,
  skipClearConfirm,
} from "@/lib/lineup/lineupDialogs";
import type { SavedLineup } from "@/lib/lineup/lineupTypes";
import type { LineupEvent } from "@/lib/lineup/lineupLogic";
import type { SavedLineupTileData } from "@/lib/lineup/matchLineupState";
import { LineupClearDialog } from "./LineupClearDialog";
import { LineupFormationDialog } from "./LineupFormationDialog";
import { LineupLeaveDialog } from "./LineupLeaveDialog";
import { LineupSaveDialog } from "./LineupSaveDialog";
import { SavedLineupsDialog } from "./SavedLineupsDialog";

/** Faux `Storage` en mémoire. */
function fakeStorage(initial: Record<string, string> = {}): Storage {
  const data = new Map(Object.entries(initial));
  return {
    get length() {
      return data.size;
    },
    clear: () => data.clear(),
    getItem: (key) => data.get(key) ?? null,
    key: (index) => [...data.keys()][index] ?? null,
    removeItem: (key) => void data.delete(key),
    setItem: (key, value) => void data.set(key, value),
  };
}

function saved(id: string, name: string, zones: Record<number, string> = {}, liberoId: string | null = null): SavedLineup {
  return {
    id,
    name,
    nameKey: name.trim().toLowerCase().replace(/\s+/g, " "),
    slots: { zones, liberoId, formationId: null },
    updatedAt: null,
  };
}

describe("isValidLineupName", () => {
  it("refuse un nom vide ou d'espaces", () => {
    expect(isValidLineupName("")).toBe(false);
    expect(isValidLineupName("   ")).toBe(false);
  });

  it("accepte 40 caractères après trim, refuse 41", () => {
    expect(isValidLineupName("a".repeat(LINEUP_NAME_MAX_LENGTH))).toBe(true);
    expect(isValidLineupName(`  ${"a".repeat(40)}  `)).toBe(true);
    expect(isValidLineupName("a".repeat(41))).toBe(false);
  });
});

describe("skipClearConfirm", () => {
  it("est faux sans valeur, vrai après setSkipClearConfirm", () => {
    const storage = fakeStorage();
    expect(skipClearConfirm(storage)).toBe(false);
    setSkipClearConfirm(storage);
    expect(storage.getItem("viro.lineup.skipClearConfirm")).toBe("true");
    expect(LINEUP_SKIP_CLEAR_CONFIRM_KEY).toBe("viro.lineup.skipClearConfirm");
    expect(skipClearConfirm(storage)).toBe(true);
  });

  it("ne plante pas sans stockage ou si le stockage lève", () => {
    expect(skipClearConfirm(null)).toBe(false);
    expect(() => setSkipClearConfirm(null)).not.toThrow();
    const broken = {
      getItem: () => {
        throw new Error("indisponible");
      },
      setItem: () => {
        throw new Error("indisponible");
      },
    } as unknown as Storage;
    expect(skipClearConfirm(broken)).toBe(false);
    expect(() => setSkipClearConfirm(broken)).not.toThrow();
  });
});

describe("savedLineupWarningLabels", () => {
  it("ne renvoie rien à 0", () => {
    expect(savedLineupWarningLabels({ unavailable: 0, unconfirmed: 0 })).toEqual([]);
  });

  it("renvoie les libellés de l'app avec leur ton", () => {
    expect(savedLineupWarningLabels({ unavailable: 1, unconfirmed: 2 })).toEqual([
      { tone: "danger", label: "1 non dispo" },
      { tone: "warning", label: "2 non confirmés" },
    ]);
    expect(savedLineupWarningLabels({ unavailable: 0, unconfirmed: 1 })).toEqual([
      { tone: "warning", label: "1 non confirmé" },
    ]);
  });
});

describe("findLineupByName", () => {
  const lineups = [saved("a", "Six de base"), saved("b", "Plan B")];

  it("trouve par nameKey (casse et espaces ignorés)", () => {
    expect(findLineupByName(lineups, "  six   DE base ")?.id).toBe("a");
    expect(findLineupByName(lineups, "Autre")).toBeNull();
  });
});

describe("savedLineupFilledLabel", () => {
  it("compte les cases et le libéro, sur 6 au volley", () => {
    expect(savedLineupFilledLabel(saved("a", "x", { 1: "m1", 2: "m2" }, "m3"), null)).toBe("2/6 (+ libéro)");
  });

  it("ignore les cases au-delà de la formation (jamais « 12/11 »)", () => {
    const formation = lineupFormationsFor("football")[0];
    const total = formation.positions.length;
    expect(savedLineupFilledLabel(saved("a", "x", { 1: "m1", [total + 1]: "m2" }), formation)).toBe(`1/${total}`);
  });

  it("compte sur le nombre de postes de la formation", () => {
    const formation = lineupFormationsFor("football")[0];
    expect(savedLineupFilledLabel(saved("a", "x", { 1: "m1" }), formation)).toBe(`1/${formation.positions.length}`);
  });
});

describe("LineupFormationDialog", () => {
  it("liste les formations du sport avec la sélection cochée", () => {
    const formations = lineupFormationsFor("football");
    const html = renderToStaticMarkup(
      createElement(LineupFormationDialog, {
        formations,
        selectedId: formations[1].id,
        onSelect: () => undefined,
        onClose: () => undefined,
      }),
    );
    expect(html).toContain(lineupCopy.formationSheetTitle);
    expect(html.match(/role="radio"/g)).toHaveLength(formations.length);
    expect(html.match(/aria-checked="true"/g)).toHaveLength(1);
  });
});

describe("SavedLineupsDialog", () => {
  const event = {
    teamMemberIds: ["m1", "m2", "m3"],
    excludedMemberIds: [],
    rsvpByMemberId: { m1: "yes", m2: "no" },
  } as unknown as LineupEvent;
  const players = {
    m1: { initials: "AB", firstName: "Alice", lastName: "B", fullName: "Alice B" },
    m2: { initials: "CD", firstName: "Chloé", lastName: "D", fullName: "Chloé D" },
  };

  function render(tiles: SavedLineupTileData[], extra: Record<string, unknown> = {}): string {
    return renderToStaticMarkup(
      createElement(SavedLineupsDialog, {
        sport: "volleyball",
        event,
        players,
        tiles,
        onLoad: () => undefined,
        onDelete: async () => undefined,
        onClose: () => undefined,
        ...extra,
      }),
    );
  }

  it("affiche initiales, nom, alertes et libellé accessible de la tuile", () => {
    const lineup = saved("a", "Six de base", { 1: "m1", 2: "m2", 3: "m3" });
    const html = render([{ lineup, warnings: { unavailable: 1, unconfirmed: 1 }, formation: null }]);
    expect(html).toContain("Six de base");
    expect(html).toContain("AB");
    expect(html).toContain("CD");
    expect(html).toContain("1 non dispo");
    expect(html).toContain("1 non confirmé");
    expect(html).toContain("3/6");
    expect(html).toContain(`aria-label="${lineupCopy.avatarsSemantics("Six de base", 1, 1)}"`);
    expect(html).toContain(`aria-label="${lineupCopy.deleteTooltip}"`);
  });

  it("n'affiche aucune alerte à 0", () => {
    const lineup = saved("a", "Six de base", { 1: "m1" });
    const html = render([{ lineup, warnings: { unavailable: 0, unconfirmed: 0 }, formation: null }]);
    expect(html).not.toContain("non dispo");
    expect(html).not.toContain("non confirmé");
  });

  it("dessine les postes d'une formation", () => {
    const formation = lineupFormationsFor("football")[0];
    const lineup = { ...saved("a", "Plan A", { 1: "m1" }), slots: { zones: { 1: "m1" }, liberoId: null, formationId: formation.id } };
    const html = render([{ lineup, warnings: { unavailable: 0, unconfirmed: 0 }, formation }], { sport: "football" });
    expect(html).toContain('data-sport="football"');
    expect(html).toContain("AB");
  });

  it("affiche l'état vide et l'erreur de chargement", () => {
    expect(render([])).toContain(lineupCopy.savedEmpty);
    expect(render([], { loadFailed: true })).toContain(lineupCopy.loadError);
    expect(render([], { loading: true })).toContain(lineupCopy.savedLoading);
  });
});

describe("LineupSaveDialog et LineupClearDialog", () => {
  it("le dialog d'enregistrement préremplit le nom et borne la saisie à 40", () => {
    const html = renderToStaticMarkup(
      createElement(LineupSaveDialog, { initialName: "Plan A", existingLineups: [], onSave: async () => undefined, onClose: () => undefined }),
    );
    expect(html).toContain('value="Plan A"');
    expect(html).toContain('maxLength="40"');
  });

  it("le dialog d'effacement propose les trois choix", () => {
    const html = renderToStaticMarkup(createElement(LineupClearDialog, { onConfirm: () => undefined, onClose: () => undefined }));
    expect(html).toContain(lineupCopy.clearConfirmAction);
    expect(html).toContain(lineupCopy.clearDontAskAction);
    expect(html).toContain(lineupCopy.cancelAction);
  });
});

describe("focus des dialogs", () => {
  it("la croix de fermeture suit le contenu dans le DOM (le hook focalise le premier contrôle utile)", () => {
    const html = renderToStaticMarkup(
      createElement(LineupSaveDialog, { existingLineups: [], onSave: async () => undefined, onClose: () => undefined }),
    );
    expect(html.indexOf('<input')).toBeGreaterThan(-1);
    expect(html.indexOf('<input')).toBeLessThan(html.indexOf(`aria-label="${lineupCopy.closeTooltip}"`));
  });

  it("n'utilise pas autoFocus sur le champ à l'ouverture (le focus vient du hook, sans voler previouslyFocused)", () => {
    const html = renderToStaticMarkup(
      createElement(LineupSaveDialog, { existingLineups: [], onSave: async () => undefined, onClose: () => undefined }),
    );
    expect(html).not.toContain("autofocus");
  });
});

describe("LineupLeaveDialog", () => {
  function render(submitting: boolean): string {
    const noop = () => undefined;
    return renderToStaticMarkup(
      createElement(LineupLeaveDialog, {
        submitting,
        onSubmitAndLeave: noop,
        onDiscardAndLeave: noop,
        onClose: noop,
      }),
    );
  }

  it("propose soumettre et partir, partir sans enregistrer et rester", () => {
    const html = render(false);
    expect(html).toContain(lineupCopy.leaveConfirmTitle);
    expect(html).toContain(lineupCopy.leaveSubmitAction);
    expect(html).toContain(lineupCopy.leaveDiscardAction);
    expect(html).toContain(lineupCopy.leaveStayAction);
    expect(html).not.toContain("disabled");
  });

  it("boutons inactifs pendant l'écriture", () => {
    expect(render(true).match(/disabled=""/g)?.length).toBe(3);
  });
});
