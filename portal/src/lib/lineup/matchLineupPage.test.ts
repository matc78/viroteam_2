import { describe, expect, it } from "vitest";
import { resolveLineupFormation } from "./lineupFormations";
import { EMPTY_LINEUP_SLOTS } from "./lineupTypes";
import {
  formatLineupSubmittedAt,
  lineupBoardPlayers,
  lineupCurrentSlotCount,
  lineupFilledBadge,
  lineupMemberInitials,
  lineupTeamCoaches,
  matchLineupAccess,
  matchLineupPhase,
  parseMatchLineupTarget,
  type LineupMemberSource,
  lineupHasChanges,
  lineupLeaveDestination,
} from "./matchLineupPage";

function member(partial: Partial<LineupMemberSource> & { memberId: string }): LineupMemberSource {
  return { firstName: "", lastName: "", displayName: "", accountUid: null, ...partial };
}

const match = {
  type: "match" as const,
  teamIds: ["t1"],
  allTeams: false,
};

describe("matchLineupAccess", () => {
  it("autorise le coach de l'équipe du lien", () => {
    expect(
      matchLineupAccess({ event: match, teamId: "t1", coachTeamIds: new Set(["t1"]), clubSport: "football" }),
    ).toBe("allowed");
  });

  it("signale un match introuvable", () => {
    expect(
      matchLineupAccess({ event: null, teamId: "t1", coachTeamIds: new Set(["t1"]), clubSport: "football" }),
    ).toBe("notFound");
  });

  it("refuse un admin non coach, un coach d'une autre équipe, un entraînement, un match multi-équipes", () => {
    const base = { teamId: "t1", clubSport: "football" };
    expect(matchLineupAccess({ ...base, event: match, coachTeamIds: new Set() })).toBe("denied");
    expect(matchLineupAccess({ ...base, event: match, coachTeamIds: new Set(["t2"]) })).toBe("denied");
    expect(
      matchLineupAccess({ ...base, event: { ...match, type: "training" }, coachTeamIds: new Set(["t1"]) }),
    ).toBe("denied");
    expect(
      matchLineupAccess({
        ...base,
        event: { ...match, teamIds: ["t1", "t2"] },
        coachTeamIds: new Set(["t1", "t2"]),
      }),
    ).toBe("denied");
  });

  it("refuse une équipe du lien qui n'est pas celle du match", () => {
    expect(
      matchLineupAccess({
        event: match,
        teamId: "t2",
        coachTeamIds: new Set(["t1", "t2"]),
        clubSport: "football",
      }),
    ).toBe("denied");
  });
});

describe("parseMatchLineupTarget", () => {
  it("lit l'événement et l'équipe", () => {
    expect(parseMatchLineupTarget(new URLSearchParams("event=e1&team=t1"))).toEqual({
      eventId: "e1",
      teamId: "t1",
    });
  });

  it("renvoie null si un paramètre manque ou est vide", () => {
    expect(parseMatchLineupTarget(new URLSearchParams("event=e1"))).toBeNull();
    expect(parseMatchLineupTarget(new URLSearchParams("event=&team=t1"))).toBeNull();
  });
});

describe("lineupMemberInitials", () => {
  it("prend la première lettre du premier et du dernier mot", () => {
    expect(lineupMemberInitials("julie de la tour")).toBe("JT");
    expect(lineupMemberInitials("Max")).toBe("M");
    expect(lineupMemberInitials("  ")).toBe("?");
  });
});

describe("lineupBoardPlayers", () => {
  it("indexe par id de fiche avec initiales, prénom, nom et nom complet", () => {
    const players = lineupBoardPlayers([
      member({ memberId: "a", firstName: "Julie", lastName: "Martin", displayName: "Julie Martin" }),
      member({ memberId: "b", displayName: "Paul Durand" }),
    ]);
    expect(players.a).toEqual({ initials: "JM", firstName: "Julie", lastName: "Martin", fullName: "Julie Martin" });
    expect(players.b).toEqual({ initials: "PD", firstName: "Paul", lastName: "Durand", fullName: "Paul Durand" });
  });
});

describe("lineupTeamCoaches", () => {
  it("garde les coachs avec compte, uid = id de la fiche", () => {
    const coaches = lineupTeamCoaches(
      ["u1", "pre", "absent", "u1", "autre"],
      [
        member({ memberId: "u1", firstName: "Julie", lastName: "Martin", accountUid: "u1" }),
        member({ memberId: "pre", firstName: "Sans", lastName: "Compte" }),
        member({ memberId: "autre", firstName: "Autre", accountUid: "uid-different" }),
      ],
    );
    expect(coaches).toEqual([{ uid: "u1", firstName: "Julie" }]);
  });

  it("sans prénom, prend le premier mot du nom, sinon les initiales", () => {
    const coaches = lineupTeamCoaches(
      ["u2", "u3"],
      [
        member({ memberId: "u2", lastName: "Durand", accountUid: "u2" }),
        member({ memberId: "u3", accountUid: "u3" }),
      ],
    );
    expect(coaches).toEqual([
      { uid: "u2", firstName: "Durand" },
      { uid: "u3", firstName: "?" },
    ]);
  });
});

describe("lineupCurrentSlotCount", () => {
  it("vaut null au volley et le nombre de cases de la formation ailleurs", () => {
    expect(lineupCurrentSlotCount("volleyball", null)).toBeNull();
    expect(lineupCurrentSlotCount("football", null)).toBe(11);
    expect(lineupCurrentSlotCount("rugby", null)).toBe(15);
  });
});

describe("lineupFilledBadge", () => {
  it("compte les cases du volley, libéro à part", () => {
    expect(lineupFilledBadge({ zones: { 1: "a" }, liberoId: "l", formationId: null }, null)).toEqual({
      label: "1/6 (+ libéro)",
      complete: false,
    });
  });

  it("est complet quand toutes les cases de la formation sont prises", () => {
    const formation = resolveLineupFormation("handball", null);
    const zones = Object.fromEntries(formation!.positions.map((position) => [position.slot, `m${position.slot}`]));
    expect(lineupFilledBadge({ ...EMPTY_LINEUP_SLOTS, zones }, formation)).toEqual({
      label: "7/7",
      complete: true,
    });
  });
});

describe("formatLineupSubmittedAt", () => {
  it("écrit « 12/10 à 13h45 » comme l'app", () => {
    expect(formatLineupSubmittedAt(new Date(2026, 9, 12, 13, 45))).toBe("12/10 à 13h45");
    expect(formatLineupSubmittedAt(new Date(2026, 2, 5, 9, 5))).toBe("5/03 à 9h05");
  });
});

describe("matchLineupPhase", () => {
  const ready = {
    event: match,
    eventFailed: false,
    teamId: "t1",
    coachTeamIds: new Set(["t1"]),
    clubSport: "football",
    baseLoaded: true,
    baseFailed: false,
    proposalsLoaded: true,
    proposalsFailed: false,
    accessLoading: false,
  };

  it("attend le match, puis les fiches et la première valeur des propositions", () => {
    expect(matchLineupPhase({ ...ready, event: undefined })).toBe("loading");
    expect(matchLineupPhase({ ...ready, baseLoaded: false })).toBe("loading");
    expect(matchLineupPhase({ ...ready, proposalsLoaded: false })).toBe("loading");
    expect(matchLineupPhase(ready)).toBe("ready");
  });

  it("passe en introuvable si le match disparaît ou est annulé en direct", () => {
    expect(matchLineupPhase({ ...ready, event: null })).toBe("notFound");
  });

  it("réévalue l'accès sur le match à jour (devenu multi-équipes)", () => {
    expect(matchLineupPhase({ ...ready, event: { ...match, teamIds: ["t1", "t2"] } })).toBe("denied");
  });

  it("refuse avant d'attendre fiches ou propositions (jamais lues sans accès)", () => {
    expect(
      matchLineupPhase({ ...ready, coachTeamIds: new Set(), baseLoaded: false, proposalsLoaded: false }),
    ).toBe("denied");
  });

  it("reste en chargement tant que l'accès du club se charge (jamais de refus provisoire)", () => {
    expect(matchLineupPhase({ ...ready, accessLoading: true, coachTeamIds: new Set() })).toBe("loading");
    expect(matchLineupPhase({ ...ready, accessLoading: true, event: null })).toBe("loading");
    expect(matchLineupPhase({ ...ready, accessLoading: true })).toBe("loading");
  });

  it("signale une erreur de lecture du match, des fiches ou des propositions", () => {
    expect(matchLineupPhase({ ...ready, event: undefined, eventFailed: true })).toBe("error");
    expect(matchLineupPhase({ ...ready, baseFailed: true })).toBe("error");
    expect(matchLineupPhase({ ...ready, proposalsFailed: true })).toBe("error");
  });
});

describe("lineupHasChanges", () => {
  const placed = { ...EMPTY_LINEUP_SLOTS, zones: { 1: "a" } };

  it("jamais soumise : actif dès un joueur placé", () => {
    expect(lineupHasChanges(EMPTY_LINEUP_SLOTS, null)).toBe(false);
    expect(lineupHasChanges(placed, null)).toBe(true);
  });

  it("déjà soumise : actif seulement si la compo diffère", () => {
    expect(lineupHasChanges(placed, placed)).toBe(false);
    expect(lineupHasChanges({ ...placed, zones: { 1: "a", 2: "b" } }, placed)).toBe(true);
    expect(lineupHasChanges(EMPTY_LINEUP_SLOTS, placed)).toBe(true);
  });
});

describe("lineupLeaveDestination", () => {
  const here = "http://localhost:3000/lineup?event=e1&team=t1";

  it("lien interne vers une autre page : chemin complet", () => {
    expect(lineupLeaveDestination("/members", here)).toBe("/members");
    expect(lineupLeaveDestination("http://localhost:3000/planning?day=2#x", here)).toBe("/planning?day=2#x");
    expect(lineupLeaveDestination("/lineup?event=e2&team=t1", here)).toBe("/lineup?event=e2&team=t1");
  });

  it("même page, ancre seule ou autre site : pas de confirmation", () => {
    expect(lineupLeaveDestination(here, here)).toBeNull();
    expect(lineupLeaveDestination("#haut", here)).toBeNull();
    expect(lineupLeaveDestination("https://example.org/", here)).toBeNull();
  });
});
