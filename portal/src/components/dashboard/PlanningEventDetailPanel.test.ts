import { readFileSync } from "node:fs";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { describe, expect, it } from "vitest";

const DIR = fileURLToPath(new URL(".", import.meta.url));

describe("PlanningEventDetailPanel — lieu FFR", () => {
  it("affiche venueToFill en style atténué, pas comme une vraie valeur de lieu", () => {
    const tsx = readFileSync(join(DIR, "PlanningEventDetailPanel.tsx"), "utf8");
    const css = readFileSync(
      join(DIR, "PlanningEventDetailPanel.module.css"),
      "utf8",
    );
    const venueParagraph = tsx.match(
      /<p className=\{styles\.(\w+)\}>\s*\{federationCopy\.venueToFill/,
    );
    expect(venueParagraph?.[1]).toBeTruthy();
    const className = venueParagraph![1];
    expect(className).not.toBe("metaValue");
    const rule = new RegExp(
      `\\.${className}\\s*\\{[\\s\\S]*?color:\\s*var\\(--text-(?:secondary|muted)\\)`,
    );
    expect(css).toMatch(rule);
  });
});
