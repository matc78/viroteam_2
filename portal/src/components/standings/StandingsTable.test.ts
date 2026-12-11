import { readFileSync } from "node:fs";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { describe, expect, it } from "vitest";

const DIR = fileURLToPath(new URL(".", import.meta.url));

describe("StandingsTable", () => {
  it("n’affiche pas la colonne Bonus (réservée au panneau saison)", () => {
    const source = readFileSync(join(DIR, "StandingsTable.tsx"), "utf8");
    expect(source).not.toMatch(/Bonus/);
    expect(source).not.toMatch(/hasBonusPoints/);
    expect(source).not.toMatch(/bonusOffensive|bonusDefensive/);
  });
});
