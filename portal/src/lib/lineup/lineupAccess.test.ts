import { describe, expect, it } from "vitest";
import { canOpenMatchLineup, matchLineupHref } from "./lineupAccess";

const match = { type: "match" as const, teamIds: ["t1"], allTeams: false };
const coachOfT1 = new Set(["t1"]);

describe("canOpenMatchLineup", () => {
  it("autorise le coach d'un match d'une équipe de foot", () => {
    expect(canOpenMatchLineup(match, coachOfT1, "football")).toBe(true);
  });

  it("refuse un entraînement", () => {
    expect(
      canOpenMatchLineup({ ...match, type: "training" }, coachOfT1, "football"),
    ).toBe(false);
  });

  it("refuse un événement « tout le club »", () => {
    expect(
      canOpenMatchLineup({ ...match, allTeams: true }, coachOfT1, "football"),
    ).toBe(false);
  });

  it("refuse un match de deux équipes", () => {
    expect(
      canOpenMatchLineup(
        { ...match, teamIds: ["t1", "t2"] },
        new Set(["t1", "t2"]),
        "football",
      ),
    ).toBe(false);
  });

  it("refuse un non-coach de l'équipe (admin, coach d'une autre équipe)", () => {
    expect(canOpenMatchLineup(match, new Set(), "football")).toBe(false);
    expect(canOpenMatchLineup(match, new Set(["t2"]), "football")).toBe(false);
  });

  it("refuse un sport sans compo", () => {
    expect(canOpenMatchLineup(match, coachOfT1, "tennis")).toBe(false);
    expect(canOpenMatchLineup(match, coachOfT1, null)).toBe(false);
  });

  it("normalise le sport du club", () => {
    expect(canOpenMatchLineup(match, coachOfT1, "Volley-ball")).toBe(true);
  });
});

describe("matchLineupHref", () => {
  it("encode l'événement et l'équipe", () => {
    expect(matchLineupHref("e 1", "t")).toBe("/lineup?event=e%201&team=t");
  });
});
