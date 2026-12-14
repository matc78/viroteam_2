import { readFileSync } from "node:fs";
import { createElement } from "react";
import { renderToStaticMarkup } from "react-dom/server";
import { describe, expect, it } from "vitest";
import { lineupFormationsFor, type LineupSport } from "@/lib/lineup/lineupFormations";
import { LINEUP_PITCH_ASPECT_RATIO, LINEUP_VOLLEY_ASPECT_RATIO, LineupPitchSvg } from "./LineupPitchSvg";

const SPORTS: LineupSport[] = ["volleyball", "football", "rugby", "handball", "basketball"];

function render(sport: LineupSport, options: { compact?: boolean; children?: string } = {}): string {
  const formation = lineupFormationsFor(sport)[0] ?? null;
  return renderToStaticMarkup(
    createElement(
      LineupPitchSvg,
      { sport, formation, compact: options.compact },
      options.children === undefined ? undefined : createElement("span", null, options.children),
    ),
  );
}

describe("LineupPitchSvg", () => {
  it.each(SPORTS)("dessine un seul <svg> décoratif pour %s", (sport) => {
    const html = render(sport);
    expect(html.match(/<svg/g)).toHaveLength(1);
    expect(html).toContain('aria-hidden="true"');
    expect(html).toContain(`data-sport="${sport}"`);
  });

  it("garde le ratio portrait des terrains entiers et 3:2 pour le demi-terrain volley", () => {
    expect(render("football")).toContain(`aspect-ratio:${LINEUP_PITCH_ASPECT_RATIO}`);
    expect(render("volleyball")).toContain(`aspect-ratio:${LINEUP_VOLLEY_ASPECT_RATIO}`);
    expect(LINEUP_VOLLEY_ASPECT_RATIO).toBe(1.5);
  });

  it("trace les bandes de tonte sur l'herbe seulement", () => {
    expect(render("football").match(/data-stripe/g)).toHaveLength(5);
    expect(render("rugby").match(/data-stripe/g)).toHaveLength(5);
    expect(render("handball")).not.toContain("data-stripe");
    expect(render("basketball")).not.toContain("data-stripe");
    expect(render("volleyball")).not.toContain("data-stripe");
  });

  it("dessine le filet et la ligne des 3 m au volley", () => {
    const html = render("volleyball");
    expect(html).toContain("data-net");
    expect(html.match(/data-attack-line/g)).toHaveLength(1);
  });

  it("place les enfants dans le calque des cases, au-dessus du dessin", () => {
    const html = render("football", { children: "Case" });
    expect(html.indexOf("</svg>")).toBeLessThan(html.indexOf("Case"));
    expect(html).toContain("<span>Case</span>");
  });

  it("n'ouvre pas de calque sans enfants", () => {
    expect(render("football")).not.toContain("<span");
  });

  it("marque le mini-terrain compact", () => {
    expect(render("football", { compact: true })).toContain("data-compact");
    expect(render("football")).not.toContain("data-compact");
  });

  it("ne met aucune couleur hexadécimale dans le module CSS", () => {
    const css = readFileSync(new URL("./LineupPitchSvg.module.css", import.meta.url), "utf8");
    expect(css).not.toMatch(/#[0-9a-f]{3,6}\b/i);
  });
});
