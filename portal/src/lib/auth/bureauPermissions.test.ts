import { describe, expect, it } from "vitest";
import { buildClubAccess } from "@/lib/auth/permissions";
import {
  bureauCapabilities,
  isBureauRouteAllowed,
} from "@/lib/auth/bureauPermissions";

/** Capacités d'une fiche décrite par ses droits et ses équipes. */
function capsFor(member: {
  permissions?: string[];
  coachTeamIds?: string[];
  teamIds?: string[];
}) {
  return bureauCapabilities(
    buildClubAccess({
      permissions: member.permissions ?? [],
      coachTeamIds: member.coachTeamIds ?? [],
      teamIds: member.teamIds ?? [],
    }),
  );
}

describe("bureauCapabilities — pages Membres et Équipes", () => {
  it("les ouvre à qui voit tout le club", () => {
    const caps = capsFor({ permissions: ["manageMembers"] });
    expect(caps.navHrefs).toContain("/members");
    expect(caps.navHrefs).toContain("/teams");
    expect(caps.navHrefs).not.toContain("/team");
  });

  it("les ouvre au coach d'une équipe, sans droit club", () => {
    const caps = capsFor({ coachTeamIds: ["t1"], teamIds: ["t1"] });
    expect(caps.navHrefs).toContain("/members");
    expect(caps.navHrefs).toContain("/teams");
  });

  it("les retire à un responsable cotisations sans équipe (vue Équipe à la place)", () => {
    const caps = capsFor({ permissions: ["manageFees", "viewFees"] });
    expect(caps.isStaff).toBe(true);
    expect(caps.navHrefs).not.toContain("/members");
    expect(caps.navHrefs).not.toContain("/teams");
    expect(caps.navHrefs).toContain("/team");
    expect(caps.navHrefs).toContain("/fees");
    expect(isBureauRouteAllowed("/members", caps)).toBe(false);
    expect(isBureauRouteAllowed("/teams", caps)).toBe(false);
  });

  it("les retire au seul droit planning, comme l'app (canOpenMembers)", () => {
    const caps = capsFor({ permissions: ["manageEvents"] });
    expect(caps.seesWholeClub).toBe(true);
    expect(caps.navHrefs).not.toContain("/members");
    expect(caps.navHrefs).not.toContain("/teams");
    expect(caps.navHrefs).toContain("/team");
  });

  it("les ouvre au droit équipes seul", () => {
    const caps = capsFor({ permissions: ["manageTeams"] });
    expect(caps.navHrefs).toContain("/members");
    expect(caps.navHrefs).toContain("/teams");
  });

  it("garde la vue Équipe pour un joueur", () => {
    const caps = capsFor({ teamIds: ["t1"] });
    expect(caps.navHrefs).toContain("/team");
    expect(caps.navHrefs).not.toContain("/members");
    expect(caps.navHrefs).not.toContain("/teams");
  });
});

describe("bureauCapabilities — paramètres et compte", () => {
  it("réserve /settings au droit Paramètres du club", () => {
    expect(capsFor({}).navHrefs).not.toContain("/settings");
    expect(
      capsFor({ permissions: ["manageClubSettings"] }).navHrefs,
    ).toContain("/settings");
    expect(capsFor({ permissions: ["admin"] }).navHrefs).toContain("/settings");
  });

  it("réserve les classements du club aux administrateurs", () => {
    expect(capsFor({}).navHrefs).not.toContain("/club-standings");
    expect(
      capsFor({ permissions: ["manageTeams"] }).navHrefs,
    ).not.toContain("/club-standings");
    expect(capsFor({ permissions: ["admin"] }).navHrefs).toContain(
      "/club-standings",
    );
    expect(isBureauRouteAllowed("/club-standings", capsFor({}))).toBe(false);
    // « Mes classements » reste ouvert à tout membre.
    expect(isBureauRouteAllowed("/standings", capsFor({}))).toBe(true);
  });

  it("laisse /account accessible à tout membre", () => {
    expect(isBureauRouteAllowed("/account", capsFor({}))).toBe(true);
  });
});

describe("bureauCapabilities — compo de match", () => {
  it("ouvre /lineup au coach d'une équipe", () => {
    const caps = capsFor({ coachTeamIds: ["t1"], teamIds: ["t1"] });
    expect(caps.navHrefs).toContain("/lineup");
    expect(isBureauRouteAllowed("/lineup", caps)).toBe(true);
  });

  it("la refuse à un administrateur qui n'entraîne aucune équipe et à un joueur", () => {
    expect(isBureauRouteAllowed("/lineup", capsFor({ permissions: ["admin"] }))).toBe(false);
    expect(isBureauRouteAllowed("/lineup", capsFor({ teamIds: ["t1"] }))).toBe(false);
  });
});
