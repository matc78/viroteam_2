import { readdirSync, readFileSync } from "node:fs";
import { join, relative } from "node:path";
import { fileURLToPath } from "node:url";
import { describe, expect, it } from "vitest";

/**
 * Garde-fou badges : un statut passe par `ui/StatusBadge`, un rôle par
 * `dashboard/RoleBadge`, un compteur par `ui/CountBadge`, un rang par
 * `ui/RankBadge`, un point de catégorie par `ui/ToneDot`. Pas de classe
 * `.badge` / `.rank` / `.toneDot` recodée dans un module CSS, ni de plafond
 * « 99+ » écrit à la main.
 */

const SRC_DIR = fileURLToPath(new URL("../..", import.meta.url));

function listFiles(dir: string, accept: (name: string) => boolean): string[] {
  return readdirSync(dir, { withFileTypes: true }).flatMap((entry) => {
    const path = join(dir, entry.name);
    if (entry.isDirectory()) return listFiles(path, accept);
    return accept(entry.name) ? [path] : [];
  });
}

/** Composants qui ont le droit de définir ces pastilles. */
const BADGE_OWNERS = [
  join("components", "ui", "StatusBadge.module.css"),
  join("components", "ui", "CountBadge.module.css"),
  join("components", "ui", "RankBadge.module.css"),
  join("components", "ui", "ToneDot.module.css"),
  join("components", "dashboard", "RoleBadge.module.css"),
  join("components", "ui", "CountBadge.tsx"),
  // Bloc date (jour / mois), pas une pastille de statut.
  join("components", "ui", "DateBadge.module.css"),
  // Hors espace connecté : logos des stores, pastille « Bêta » de la landing.
  join("components", "StoreBadges.module.css"),
  join("components", "landing", "Hero.module.css"),
];

type Rule = { label: string; pattern: RegExp; files: "css" | "tsx" };

const RULES: Rule[] = [
  {
    label: "pastille de statut recodée (utiliser ui/StatusBadge)",
    pattern: /^\.badge\b/gm,
    files: "css",
  },
  {
    label: "pastille de rang recodée (utiliser ui/RankBadge)",
    pattern: /^\.rank\[data-medal/gm,
    files: "css",
  },
  {
    label: "compteur recodé (utiliser ui/CountBadge)",
    pattern: /"99\+"/g,
    files: "tsx",
  },
];

describe("badgeUsage", () => {
  const cssFiles = listFiles(SRC_DIR, (name) => name.endsWith(".module.css"));
  const tsxFiles = listFiles(
    SRC_DIR,
    (name) => /\.tsx?$/.test(name) && !/\.test\.tsx?$/.test(name),
  );

  for (const rule of RULES) {
    it(rule.label, () => {
      const offenders = (rule.files === "css" ? cssFiles : tsxFiles)
        .map((path) => relative(SRC_DIR, path))
        .filter((path) => !BADGE_OWNERS.includes(path))
        .filter((path) =>
          (readFileSync(join(SRC_DIR, path), "utf8").match(rule.pattern) ?? [])
            .length > 0,
        );
      expect(offenders).toEqual([]);
    });
  }
});
