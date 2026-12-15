import { describe, expect, it } from "vitest";
import { lineupCopy } from "./lineupCopy";

describe("lineupCopy", () => {
  it("dit « Compo chargée. » sans case vidée et accorde le pluriel sinon", () => {
    expect(lineupCopy.emptiedMessage(0)).toBe("Compo chargée.");
    expect(lineupCopy.emptiedMessage(1)).toBe("1 case laissée vide (joueur non convoqué).");
    expect(lineupCopy.emptiedMessage(3)).toBe("3 cases laissées vides (joueurs non convoqués).");
  });

  it("choisit le message d'une notice selon son type", () => {
    expect(lineupCopy.noticeMessage({ kind: "emptied", count: 0 })).toBe("Compo chargée.");
    expect(lineupCopy.noticeMessage({ kind: "benched", count: 1 })).toBe("1 joueur renvoyé sur le banc.");
    expect(lineupCopy.noticeMessage({ kind: "benched", count: 2 })).toBe("2 joueurs renvoyés sur le banc.");
  });

  it("formate le compteur, les alertes et les libellés de case", () => {
    expect(lineupCopy.filledBadge(6, true)).toBe("6/6 (+ libéro)");
    expect(lineupCopy.filledBadge(9, false, 11)).toBe("9/11");
    expect(lineupCopy.unavailableBadge(1)).toBe("1 non dispo");
    expect(lineupCopy.unconfirmedBadge(2)).toBe("2 non confirmés");
    expect(lineupCopy.avatarsSemantics("Compo A", 1, 2)).toBe("Compo A : 1 non dispo, 2 non confirmés");
    expect(lineupCopy.avatarsSemantics("Compo A", 0, 0)).toBe("Compo A");
    expect(lineupCopy.zoneSpotSemantics(4, null)).toBe("Zone 4, vide");
    expect(lineupCopy.liberoSpotSemantics("Zoé")).toBe("Libéro : Zoé");
    expect(lineupCopy.myTabLabel).toBe("Toi");
  });
});
