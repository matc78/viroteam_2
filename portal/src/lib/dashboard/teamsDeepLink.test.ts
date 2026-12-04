import { describe, expect, it } from "vitest";
import { teamsPanelDeepLinkTeamId } from "./teamsDeepLink";

describe("teamsPanelDeepLinkTeamId", () => {
  it("ignore ?team= hors de /teams (panneau keep-alive ne doit pas stripper Présences)", () => {
    expect(teamsPanelDeepLinkTeamId("/attendance", "team-seniors")).toBeNull();
    expect(teamsPanelDeepLinkTeamId("/home", "team-seniors")).toBeNull();
  });

  it("conserve ?team= sur la route Équipes", () => {
    expect(teamsPanelDeepLinkTeamId("/teams", "team-seniors")).toBe(
      "team-seniors",
    );
    expect(teamsPanelDeepLinkTeamId("/teams/extra", "team-seniors")).toBe(
      "team-seniors",
    );
  });

  it("renvoie null sans query team", () => {
    expect(teamsPanelDeepLinkTeamId("/teams", null)).toBeNull();
  });
});
