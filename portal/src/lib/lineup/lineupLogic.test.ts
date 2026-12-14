import { describe, expect, it } from "vitest";
import {
  applyLineupFormation,
  benchDisplayNameParts,
  formatBenchDisplayName,
  isVolleyballSport,
  lineupBenchIds,
  lineupNameKey,
  lineupPlayerStatus,
  lineupSpotOf,
  lineupWarnings,
  loadSavedLineup,
  placePlayer,
  type LineupEvent,
} from "./lineupLogic";
import { formationSlotCount, resolveLineupFormation } from "./lineupFormations";
import { EMPTY_LINEUP_SLOTS, type LineupSlots, type SavedLineup } from "./lineupTypes";

const event: LineupEvent = {
  teamMemberIds: ["a", "b", "c", "d", "e"],
  excludedMemberIds: ["e"],
  rsvpByMemberId: { a: "yes", b: "maybe", d: "no" },
};

function slots(zones: Record<number, string>, extra: Partial<LineupSlots> = {}): LineupSlots {
  return { ...EMPTY_LINEUP_SLOTS, zones, ...extra };
}

describe("lineupPlayerStatus", () => {
  it("statuts selon convocation et RSVP", () => {
    expect(lineupPlayerStatus(event, "a")).toBe("present");
    expect(lineupPlayerStatus(event, "b")).toBe("maybe");
    expect(lineupPlayerStatus(event, "c")).toBe("unanswered");
    expect(lineupPlayerStatus(event, "d")).toBe("absent");
    expect(lineupPlayerStatus(event, "e")).toBe("notConvoked");
    expect(lineupPlayerStatus(event, "z")).toBe("notConvoked");
  });

  it("une valeur de RSVP inconnue vaut sans réponse", () => {
    const odd: LineupEvent = { ...event, rsvpByMemberId: { c: "peut-etre" } };
    expect(lineupPlayerStatus(odd, "c")).toBe("unanswered");
  });
});

describe("lineupBenchIds", () => {
  it("convoqués non placés, triés present → maybe → unanswered → absent", () => {
    expect(lineupBenchIds(event, slots({ 1: "a" }))).toEqual(["b", "c", "d"]);
  });

  it("à statut égal, garde l'ordre de teamMemberIds", () => {
    const ev: LineupEvent = {
      teamMemberIds: ["x", "y", "z"],
      excludedMemberIds: [],
      rsvpByMemberId: { z: "yes", x: "yes" },
    };
    expect(lineupBenchIds(ev, EMPTY_LINEUP_SLOTS)).toEqual(["x", "z", "y"]);
  });
});

describe("lineupSpotOf", () => {
  it("zone, libéro ou banc", () => {
    const s = slots({ 3: "a" }, { liberoId: "b" });
    expect(lineupSpotOf(s, "a")).toEqual({ kind: "zone", zone: 3 });
    expect(lineupSpotOf(s, "b")).toEqual({ kind: "libero" });
    expect(lineupSpotOf(s, "c")).toBeNull();
  });
});

describe("placePlayer", () => {
  it("banc → case vide", () => {
    expect(placePlayer(EMPTY_LINEUP_SLOTS, "a", { kind: "zone", zone: 1 })).toEqual(
      slots({ 1: "a" }),
    );
  });

  it("banc → case occupée : l'occupant revient au banc", () => {
    const result = placePlayer(slots({ 1: "b" }), "a", { kind: "zone", zone: 1 });
    expect(result).toEqual(slots({ 1: "a" }));
    expect(Object.values(result.zones)).not.toContain("b");
  });

  it("case → case occupée : échange", () => {
    const result = placePlayer(slots({ 1: "a", 2: "b" }), "a", { kind: "zone", zone: 2 });
    expect(result).toEqual(slots({ 1: "b", 2: "a" }));
  });

  it("case → banc", () => {
    expect(placePlayer(slots({ 1: "a" }), "a", { kind: "bench" })).toEqual(EMPTY_LINEUP_SLOTS);
  });

  it("joueur en zone 4 déposé en libéro n'est plus en zone 4", () => {
    const result = placePlayer(slots({ 4: "a" }), "a", { kind: "libero" });
    expect(result.zones[4]).toBeUndefined();
    expect(result.liberoId).toBe("a");
  });

  it("ne modifie pas le placement d'origine", () => {
    const original = slots({ 1: "a" });
    placePlayer(original, "a", { kind: "bench" });
    expect(original.zones).toEqual({ 1: "a" });
  });
});

describe("loadSavedLineup", () => {
  function saved(s: LineupSlots): SavedLineup {
    return { id: "saved1", name: "Six de base", nameKey: "six de base", slots: s, updatedAt: null };
  }

  it("garde a et d, retire e et z (emptied === 2)", () => {
    const loaded = loadSavedLineup(saved(slots({ 1: "a", 2: "d", 3: "e", 4: "z" })), event);
    expect(loaded.slots).toEqual(slots({ 1: "a", 2: "d" }));
    expect(loaded.emptied).toBe(2);
  });

  it("joueur plus convoqué et libéro exclu → emptied === 2", () => {
    const loaded = loadSavedLineup(
      saved(slots({ 1: "a", 2: "z" }, { liberoId: "e", formationId: "f1" })),
      event,
    );
    expect(loaded.slots).toEqual(slots({ 1: "a" }, { liberoId: null, formationId: "f1" }));
    expect(loaded.emptied).toBe(2);
  });
});

describe("lineupWarnings", () => {
  it("unavailable et unconfirmed", () => {
    const s = slots({ 1: "a", 2: "b", 3: "c", 4: "d", 5: "e" });
    expect(lineupWarnings(s, event)).toEqual({ unavailable: 2, unconfirmed: 2 });
  });
});

describe("lineupNameKey", () => {
  it("normalise casse et espaces", () => {
    expect(lineupNameKey("  Six  de Base ")).toBe("six de base");
  });
});

describe("isVolleyballSport", () => {
  it("accepte Volleyball / volleyball / Volley-Ball", () => {
    expect(isVolleyballSport("Volleyball")).toBe(true);
    expect(isVolleyballSport("volleyball")).toBe(true);
    expect(isVolleyballSport(" Volley-Ball ")).toBe(true);
    expect(isVolleyballSport("Football")).toBe(false);
    expect(isVolleyballSport("")).toBe(false);
  });
});

describe("benchDisplayNameParts", () => {
  it("prénom + nom renseignés", () => {
    expect(benchDisplayNameParts({ firstName: "Matia", lastName: "Cilly", fallbackFirstName: "?" })).toEqual({
      firstName: "Matia",
      lastName: "Cilly",
    });
  });

  it("nom seul → pas de double via displayName", () => {
    expect(
      benchDisplayNameParts({
        firstName: null,
        lastName: "Dupont",
        displayName: "Dupont",
        fallbackFirstName: "?",
      }),
    ).toEqual({ firstName: "", lastName: "Dupont" });
  });

  it("displayName seul → découpe prénom / reste", () => {
    expect(
      benchDisplayNameParts({ displayName: "Jean Dupont", fallbackFirstName: "?" }),
    ).toEqual({ firstName: "Jean", lastName: "Dupont" });
  });

  it("displayName d'un seul mot → prénom seul", () => {
    expect(benchDisplayNameParts({ displayName: "Jean", fallbackFirstName: "?" })).toEqual({
      firstName: "Jean",
      lastName: "",
    });
  });

  it("tout vide → fallback", () => {
    expect(benchDisplayNameParts({ fallbackFirstName: "?" })).toEqual({
      firstName: "?",
      lastName: "",
    });
  });
});

describe("formatBenchDisplayName", () => {
  it("place suffisante → prénom + nom complets", () => {
    expect(formatBenchDisplayName({ firstName: "Matia", lastName: "Cilly", maxChars: 20 })).toBe(
      "Matia Cilly",
    );
  });

  it("place limitée → prénom + préfixe du nom + point", () => {
    // « Matia Cilly » = 11 caractères ; « Matia Cil. » = 10.
    expect(formatBenchDisplayName({ firstName: "Matia", lastName: "Cilly", maxChars: 10 })).toBe(
      "Matia Cil.",
    );
  });

  it("sans nom → prénom seul", () => {
    expect(formatBenchDisplayName({ firstName: "Matia", lastName: "", maxChars: 20 })).toBe("Matia");
  });

  it("prénom trop long → ellipsis", () => {
    expect(formatBenchDisplayName({ firstName: "Christopher", lastName: "", maxChars: 5 })).toBe(
      "Chri…",
    );
  });

  it("prénom seul trop long même avec le nom → ellipsis sur le prénom", () => {
    expect(formatBenchDisplayName({ firstName: "Christopher", lastName: "Dupont", maxChars: 5 })).toBe(
      "Chri…",
    );
  });

  it("nom seul → tronqué si besoin", () => {
    expect(formatBenchDisplayName({ firstName: "", lastName: "Dupont", maxChars: 4 })).toBe("Dup…");
  });

  it("tout vide → chaîne vide", () => {
    expect(formatBenchDisplayName({ firstName: " ", lastName: "", maxChars: 4 })).toBe("");
  });
});

describe("applyLineupFormation", () => {
  it("foot11 → foot8_331 : joueurs en 9, 10, 11 retournent au banc", () => {
    const foot8 = resolveLineupFormation("football", "foot8_331");
    expect(foot8).not.toBeNull();
    const slotCount = formationSlotCount(foot8!);
    const zones: Record<number, string> = {};
    for (let i = 1; i <= 11; i++) zones[i] = `p${i}`;
    const result = applyLineupFormation(slots(zones, { liberoId: "l" }), {
      formationId: "foot8_331",
      slotCount,
    });
    expect(slotCount).toBe(8);
    expect(result.benched).toBe(3);
    expect(Object.keys(result.slots.zones).map(Number).sort((x, y) => x - y)).toEqual([
      1, 2, 3, 4, 5, 6, 7, 8,
    ]);
    expect(result.slots.formationId).toBe("foot8_331");
    expect(result.slots.liberoId).toBe("l");
  });

  it("ne renvoie personne au banc si tout tient", () => {
    const result = applyLineupFormation(slots({ 1: "a", 2: "b" }), {
      formationId: "f",
      slotCount: 11,
    });
    expect(result.benched).toBe(0);
    expect(result.slots.zones).toEqual({ 1: "a", 2: "b" });
  });
});
