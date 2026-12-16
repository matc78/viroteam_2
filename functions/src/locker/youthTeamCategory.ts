// Parité : port fidèle de `lib/utils/youth_team_category.dart` et de
// `teamCategoriesForSport` (`lib/utils/team_categories.dart`). Toute
// modification d'un côté doit être reportée de l'autre (mêmes catégories par
// sport, même normalisation `trim().toLowerCase()`).

/** Plafond d'âge « moins de 15 ans » (U15 / M15 / -15). */
export const UNDER_15_TEAM_CATEGORY_MAX_AGE = 15;

/** Catégories nominales (sans U/M/-) considérées comme moins de 15 ans. */
const UNDER_15_NAMED_CATEGORIES = new Set<string>([
  // Tennis (parcours enfants)
  "galaxie rouge",
  "galaxie orange",
  "galaxie vert",
  // Judo
  "éveil",
  "mini-poussin",
  "poussin",
  "benjamin",
  "minime",
  // Natation
  "avenirs",
  "benjamins",
]);

/** Catégories d'équipe suggérées selon le sport du club (catalogue de l'app). */
export function teamCategoriesForSport(sportName: string): string[] {
  const sport = sportName.toLowerCase().trim().replace(/-/g, "");
  switch (sport) {
    case "football":
      return [
        "U7", "U8", "U9", "U10", "U11", "U12", "U13", "U14", "U15", "U16", "U17", "U18",
        "U19", "Sénior", "Vétéran", "Féminines", "Loisir",
      ];
    case "basketball":
      return ["U7", "U9", "U11", "U13", "U15", "U17", "U18", "U20", "Sénior", "Sénior +", "Loisir"];
    case "volleyball":
      return ["M7", "M9", "M11", "M13", "M15", "M18", "M21", "Sénior", "Loisir", "Soft"];
    case "handball":
      return ["-9", "-11", "-13", "-15", "-18", "Sénior", "Féminines", "Loisir"];
    case "rugby":
      return ["M6", "M8", "M10", "M12", "M14", "M16", "M19", "Sénior", "Vétéran (+35)", "Loisir"];
    case "tennis":
      return [
        "Galaxie Rouge", "Galaxie Orange", "Galaxie Vert", "11/12 ans", "13/14 ans", "15/16 ans",
        "17/18 ans", "Sénior", "Sénior +", "Loisir",
      ];
    case "judo":
      return ["Éveil", "Mini-poussin", "Poussin", "Benjamin", "Minime", "Cadet", "Junior", "Sénior", "Vétéran"];
    case "natation":
      return [
        "Avenirs", "Benjamins", "Juniors 1", "Juniors 2", "Juniors 3", "Juniors 4", "Séniors", "Masters",
      ];
    default:
      return ["U13", "U15", "U17", "Sénior", "Loisir"];
  }
}

/**
 * Vrai si `category` désigne une équipe de jeunes selon `maxAge` (13 par
 * défaut). Reconnaît `U15`, `M14`, `-13`, les plages `13/14 ans` et, pour le
 * plafond 15 ans, les libellés nominaux du catalogue (judo, natation, tennis).
 */
export function isYouthTeamCategory(category: string | null | undefined, maxAge = 13): boolean {
  if (category === null || category === undefined) return false;
  const normalized = category.trim().toLowerCase();
  if (normalized === "") return false;

  if (maxAge >= UNDER_15_TEAM_CATEGORY_MAX_AGE && UNDER_15_NAMED_CATEGORIES.has(normalized)) {
    return true;
  }

  const match = /(?:^|[^a-z0-9])(?:u|m|-)(\d{1,2})(?:[^0-9]|$)/.exec(normalized);
  if (match) {
    const age = Number.parseInt(match[1], 10);
    if (Number.isFinite(age)) return age <= maxAge;
  }

  const range = /(\d{1,2})\s*\/\s*(\d{1,2})\s*ans/.exec(normalized);
  if (range) {
    const high = Number.parseInt(range[2], 10);
    if (Number.isFinite(high)) return high <= maxAge;
  }

  return false;
}

/** Vrai si `category` correspond à des joueurs de moins de 15 ans. */
export function isUnder15TeamCategory(category: string | null | undefined): boolean {
  return isYouthTeamCategory(category, UNDER_15_TEAM_CATEGORY_MAX_AGE);
}

/** Sous-ensemble des catégories du catalogue du sport ≤ 15 ans. */
export function under15TeamCategoriesForSport(sportName: string): string[] {
  return teamCategoriesForSport(sportName).filter((c) => isUnder15TeamCategory(c));
}

/**
 * Vrai si au moins une équipe de `teams` a une catégorie moins de 15 ans.
 * Sans équipe, `false`. Si `sport` est fourni, un match exact sur le
 * sous-ensemble catalogue du sport est aussi accepté.
 */
export function memberHasUnder15Team({
  teams,
  sport,
}: {
  teams: Iterable<{ category?: string | null }>;
  sport?: string | null;
}): boolean {
  const catalog =
    sport === null || sport === undefined || sport.trim() === ""
      ? new Set<string>()
      : new Set(under15TeamCategoriesForSport(sport).map((c) => c.toLowerCase()));

  for (const team of teams) {
    const category = team.category;
    if (category === null || category === undefined || category.trim() === "") continue;
    if (catalog.has(category.trim().toLowerCase())) return true;
    if (isUnder15TeamCategory(category)) return true;
  }
  return false;
}
