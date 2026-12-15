import { Timestamp } from "firebase/firestore";
import { describe, expect, it } from "vitest";
import {
  EMPTY_LINEUP_SLOTS,
  isLineupEmpty,
  lineupFilledCount,
  lineupMemberIds,
  lineupSlotsEqual,
  lineupSlotsToFirestore,
  parseLineupSlots,
  parseMatchLineup,
  parseSavedLineup,
  type LineupSlots,
} from "./lineupTypes";

describe("parseLineupSlots", () => {
  it("ignore les clés hors 1..15, non numériques et les valeurs invalides", () => {
    const slots = parseLineupSlots({
      slots: {
        "0": "zero",
        "1": "a",
        "15": "o",
        "16": "trop",
        x: "nan",
        "2": 42,
        "3": "",
        "4": null,
      },
    });
    expect(slots.zones).toEqual({ 1: "a", 15: "o" });
  });

  it("transforme un libéro ou une formation vides en null", () => {
    const slots = parseLineupSlots({ slots: {}, liberoId: "", formation: "" });
    expect(slots.liberoId).toBeNull();
    expect(slots.formationId).toBeNull();
  });

  it("tolère l'absence de champs", () => {
    expect(parseLineupSlots({})).toEqual(EMPTY_LINEUP_SLOTS);
  });
});

describe("lineupSlotsToFirestore", () => {
  it("produit des clés textuelles", () => {
    const out = lineupSlotsToFirestore({
      zones: { 1: "a", 9: "b" },
      liberoId: null,
      formationId: null,
    });
    expect(out).toEqual({
      slots: { "1": "a", "9": "b" },
      liberoId: null,
      formation: null,
    });
  });

  it("aller-retour sans perte", () => {
    const s: LineupSlots = {
      zones: { 1: "a", 9: "b", 15: "c" },
      liberoId: "l",
      formationId: "foot11_442",
    };
    const back = parseLineupSlots(lineupSlotsToFirestore(s));
    expect(back).toEqual(s);
    expect(lineupSlotsEqual(back, s)).toBe(true);
  });
});

describe("helpers de compo", () => {
  it("lineupMemberIds inclut le libéro", () => {
    const ids = lineupMemberIds({
      zones: { 1: "a", 2: "b" },
      liberoId: "l",
      formationId: null,
    });
    expect([...ids].sort()).toEqual(["a", "b", "l"]);
  });

  it("isLineupEmpty ignore la formation", () => {
    expect(isLineupEmpty({ ...EMPTY_LINEUP_SLOTS, formationId: "x" })).toBe(true);
    expect(isLineupEmpty({ ...EMPTY_LINEUP_SLOTS, liberoId: "l" })).toBe(false);
    expect(isLineupEmpty({ ...EMPTY_LINEUP_SLOTS, zones: { 1: "a" } })).toBe(false);
  });

  it("lineupSlotsEqual détecte les différences", () => {
    const a: LineupSlots = { zones: { 1: "a" }, liberoId: null, formationId: null };
    expect(lineupSlotsEqual(a, { ...a, zones: { 1: "b" } })).toBe(false);
    expect(lineupSlotsEqual(a, { ...a, zones: { 1: "a", 2: "c" } })).toBe(false);
    expect(lineupSlotsEqual(a, { ...a, liberoId: "l" })).toBe(false);
    expect(lineupSlotsEqual(a, { ...a, formationId: "f" })).toBe(false);
  });
});

describe("parseSavedLineup / parseMatchLineup", () => {
  it("lit une compo enregistrée", () => {
    const at = new Date("2026-01-02T03:04:05Z");
    const l = parseSavedLineup("l1", {
      name: "Titulaires",
      nameKey: "titulaires",
      slots: { "1": "a" },
      updatedAt: Timestamp.fromDate(at),
    });
    expect(l.id).toBe("l1");
    expect(l.name).toBe("Titulaires");
    expect(l.nameKey).toBe("titulaires");
    expect(l.slots.zones).toEqual({ 1: "a" });
    expect(l.updatedAt?.getTime()).toBe(at.getTime());
  });

  it("met null si la date n'est pas un Timestamp", () => {
    expect(parseSavedLineup("l", {}).updatedAt).toBeNull();
    expect(parseSavedLineup("l", { updatedAt: "x" }).updatedAt).toBeNull();
    expect(parseSavedLineup("l", {}).name).toBe("");
  });

  it("lit une proposition de coach", () => {
    const m = parseMatchLineup("coach1", {
      slots: { "2": "b" },
      liberoId: "l",
      formation: "foot11_442",
      sourceLineupId: "s1",
      sourceLineupName: "Source",
      updatedAt: Timestamp.fromDate(new Date(1000)),
    });
    expect(m.coachUid).toBe("coach1");
    expect(m.slots.liberoId).toBe("l");
    expect(m.slots.formationId).toBe("foot11_442");
    expect(m.sourceLineupId).toBe("s1");
    expect(m.sourceLineupName).toBe("Source");
    expect(m.submittedAt?.getTime()).toBe(1000);
  });

  it("met null aux sources absentes", () => {
    const m = parseMatchLineup("c", {});
    expect(m.sourceLineupId).toBeNull();
    expect(m.sourceLineupName).toBeNull();
    expect(m.submittedAt).toBeNull();
  });
});

describe("lineupFilledCount", () => {
  it("compte les cases remplies parmi les `slotCount` premières", () => {
    const slots: LineupSlots = { zones: { 1: "a", 2: "b", 12: "c" }, liberoId: null, formationId: null };
    expect(lineupFilledCount(slots, 11)).toBe(2);
    expect(lineupFilledCount(slots, 12)).toBe(3);
    expect(lineupFilledCount(EMPTY_LINEUP_SLOTS, 6)).toBe(0);
  });
});
