import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import { describe, expect, it } from "vitest";
import { LINEUP_MAX_SLOT_KEY } from "./lineupTypes";
import {
  formationLabel,
  formationSlotCount,
  lineupFormationsFor,
  lineupSportFor,
  lineupStandardStarters,
  positionFullLabel,
  positionOf,
  positionShortLabel,
  resolveLineupFormation,
  type LineupPositionRole,
  type LineupSport,
} from "./lineupFormations";

const FORMATION_SPORTS: LineupSport[] = ["football", "rugby", "handball", "basketball"];

const dartSource = readFileSync(
  resolve(__dirname, "../../../../lib/services/lineup/lineup_formations.dart"),
  "utf8",
);
const dartCopy = readFileSync(
  resolve(__dirname, "../../../../lib/copy/app_copy_lineup.dart"),
  "utf8",
);

describe("lineupSportFor", () => {
  it("reconnaît les sports collectifs, accents et tirets compris", () => {
    expect(lineupSportFor("Volley-Ball")).toBe("volleyball");
    expect(lineupSportFor("football")).toBe("football");
    expect(lineupSportFor(" Rugby ")).toBe("rugby");
    expect(lineupSportFor("Hand-ball")).toBe("handball");
    expect(lineupSportFor("basketball")).toBe("basketball");
  });

  it("renvoie null pour un sport individuel ou inconnu", () => {
    expect(lineupSportFor("tennis")).toBeNull();
    expect(lineupSportFor("autre")).toBeNull();
    expect(lineupSportFor(null)).toBeNull();
    expect(lineupSportFor(undefined)).toBeNull();
  });
});

describe("formations", () => {
  it("chaque sport à formation en propose au moins une, le volley aucune", () => {
    for (const sport of FORMATION_SPORTS) {
      expect(lineupFormationsFor(sport).length, sport).toBeGreaterThan(0);
    }
    expect(lineupFormationsFor("volleyball")).toEqual([]);
  });

  it("cases 1..N contiguës, positions dans le terrain, ids uniques, libellés présents", () => {
    const ids = new Set<string>();
    for (const sport of FORMATION_SPORTS) {
      for (const formation of lineupFormationsFor(sport)) {
        expect(ids.has(formation.id), formation.id).toBe(false);
        ids.add(formation.id);
        expect(formation.sport).toBe(sport);
        const count = formationSlotCount(formation);
        expect(formation.positions.map((p) => p.slot)).toEqual(
          Array.from({ length: count }, (_, i) => i + 1),
        );
        expect(count).toBeLessThanOrEqual(LINEUP_MAX_SLOT_KEY);
        for (const position of formation.positions) {
          expect(position.x).toBeGreaterThanOrEqual(0);
          expect(position.x).toBeLessThanOrEqual(1);
          expect(position.y).toBeGreaterThanOrEqual(0);
          expect(position.y).toBeLessThanOrEqual(1);
          expect(positionShortLabel(position.role)).not.toBe("");
        }
        expect(formationLabel(formation), formation.id).not.toBe(formation.id);
      }
    }
  });

  it("la formation par défaut a l'effectif habituel du sport", () => {
    for (const sport of FORMATION_SPORTS) {
      expect(formationSlotCount(lineupFormationsFor(sport)[0]), sport).toBe(
        lineupStandardStarters(sport),
      );
    }
    expect(lineupStandardStarters("volleyball")).toBe(6);
  });

  it("formation inconnue ou absente donne la formation par défaut", () => {
    expect(resolveLineupFormation("football", null)?.id).toBe("foot11_433");
    expect(resolveLineupFormation("football", "foot8_331")?.id).toBe("foot8_331");
    expect(resolveLineupFormation("rugby", "inconnue")?.id).toBe("rugby15");
    expect(resolveLineupFormation("volleyball", null)).toBeNull();
  });

  it("positionOf trouve une case ou renvoie null", () => {
    const formation = resolveLineupFormation("football", "foot11_433")!;
    expect(positionOf(formation, 1)?.role).toBe("goalkeeper");
    expect(positionOf(formation, 12)).toBeNull();
  });

  it("rugby : le numéro de maillot est celui de la case", () => {
    for (const formation of lineupFormationsFor("rugby")) {
      for (const position of formation.positions) {
        expect(position.number).toBe(position.slot);
      }
    }
    expect(lineupFormationsFor("football")[0].positions[0].number).toBeNull();
  });

  it("libellés de formation et de poste", () => {
    expect(formationLabel(resolveLineupFormation("football", "foot11_442")!)).toBe("4-4-2");
    expect(formationLabel(resolveLineupFormation("football", "foot8_331")!)).toBe(
      "Foot à 8 · 3-3-1",
    );
    expect(positionShortLabel("striker")).toBe("BU");
    expect(positionFullLabel("striker")).toBe("Buteur");
  });
});

describe("parité avec l'app Flutter", () => {
  it("mêmes ids de formation, dans le même ordre", () => {
    const dartIds = [
      ...dartSource.matchAll(/_foot\(\s*'([^']+)'|\bid:\s*'([^']+)'/g),
    ].map((match) => match[1] ?? match[2]);
    const portalIds = FORMATION_SPORTS.flatMap((sport) =>
      lineupFormationsFor(sport).map((f) => f.id),
    );
    expect(portalIds).toEqual(dartIds);
  });

  it("mêmes cases (slot, poste, x, y, numéro) pour chaque formation", () => {
    const portal = FORMATION_SPORTS.flatMap((sport) => lineupFormationsFor(sport)).flatMap((f) =>
      f.positions.map((p) => `${f.id}|${p.slot}|${p.role}|${p.x}|${p.y}|${p.number ?? ""}`),
    );
    expect(portal.length).toBeGreaterThan(0);
    // Chaque ligne `_P(...)` du Dart (hors constantes partagées dépliées) doit exister côté portail.
    const portalCases = new Set(portal.map((line) => line.split("|").slice(1).join("|")));
    for (const match of dartSource.matchAll(/_P\(([^)]*)\)/g)) {
      const fields = Object.fromEntries(
        match[1].split(",").map((part) => part.trim().split(/:\s*/)),
      ) as Record<string, string>;
      const key = [
        fields.slot,
        fields.role.replace("_R.", ""),
        Number(fields.x),
        Number(fields.y),
        fields.number ?? "",
      ].join("|");
      expect(portalCases.has(key), key).toBe(true);
    }
  });

  it("chaque poste de l'enum Dart a une abréviation et un nom complet non vides", () => {
    const enumBody = dartSource.match(/enum LineupPositionRole \{([\s\S]*?)\n\}/)![1];
    const roles = [...enumBody.matchAll(/^\s*(\w+),/gm)].map((m) => m[1]);
    expect(roles.length).toBe(42);
    for (const role of roles) {
      expect(positionShortLabel(role as LineupPositionRole), role).not.toBe("");
      expect(positionFullLabel(role as LineupPositionRole), role).not.toBe("");
    }
  });

  it("mêmes libellés de formation et noms de poste que AppCopy", () => {
    for (const match of dartCopy.matchAll(/^\s*'((?:foot|rugby|hand|basket)\w*)' => '([^']*)',/gm)) {
      const formation = FORMATION_SPORTS.flatMap((s) => lineupFormationsFor(s)).find(
        (f) => f.id === match[1],
      );
      expect(formation, match[1]).toBeDefined();
      expect(formationLabel(formation!), match[1]).toBe(match[2]);
    }
    for (const match of dartCopy.matchAll(/LineupPositionRole\.(\w+) => '([^']*)',/g)) {
      const role = match[1] as LineupPositionRole;
      const identique =
        positionShortLabel(role) === match[2] || positionFullLabel(role) === match[2];
      expect(identique, `${role} => ${match[2]}`).toBe(true);
    }
  });
});
