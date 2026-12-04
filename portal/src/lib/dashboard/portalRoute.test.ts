import { describe, expect, it } from "vitest";
import { isAnyPortalRoutePath, isPortalRoutePath } from "./portalRoute";
import { teamsPanelDeepLinkTeamId } from "./teamsDeepLink";

describe("isPortalRoutePath", () => {
  it("matche la route exacte et ses sous-chemins", () => {
    expect(isPortalRoutePath("/planning", "/planning")).toBe(true);
    expect(isPortalRoutePath("/planning/extra", "/planning")).toBe(true);
    expect(isPortalRoutePath("/sessions", "/planning")).toBe(false);
  });
});

describe("isAnyPortalRoutePath", () => {
  it("accepte l’une des routes", () => {
    expect(isAnyPortalRoutePath("/family/messages", ["/messages", "/family/messages"])).toBe(
      true,
    );
    expect(isAnyPortalRoutePath("/attendance", ["/messages", "/family/messages"])).toBe(
      false,
    );
  });
});

/**
 * Propriété des query params deep-link : un panneau keep-alive ne doit
 * consommer / effacer que les params de SA route (régression Présences
 * vs Équipes sur `?team=`).
 */
describe("propriété des deep links keep-alive", () => {
  it("`team` Équipes : ignoré hors /teams", () => {
    expect(teamsPanelDeepLinkTeamId("/attendance", "t1")).toBeNull();
    expect(teamsPanelDeepLinkTeamId("/teams", "t1")).toBe("t1");
  });

  it("Planning ne doit stripper que sur /planning", () => {
    expect(isPortalRoutePath("/sessions", "/planning")).toBe(false);
    expect(isPortalRoutePath("/attendance", "/planning")).toBe(false);
    expect(isPortalRoutePath("/planning", "/planning")).toBe(true);
  });

  it("Import membres ne doit s’ouvrir que sur /members", () => {
    expect(isPortalRoutePath("/attendance", "/members")).toBe(false);
    expect(isPortalRoutePath("/members", "/members")).toBe(true);
  });

  it("Retour Stripe cotisations ne doit agir que sur /fees", () => {
    expect(isPortalRoutePath("/home", "/fees")).toBe(false);
    expect(isPortalRoutePath("/fees", "/fees")).toBe(true);
  });
});
