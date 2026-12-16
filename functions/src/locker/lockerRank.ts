import { LockerPerson, RankEntry } from "./lockerTypes";

function nameOf(people: Record<string, LockerPerson>, memberId: string): string {
  return people[memberId]?.name ?? "";
}

/**
 * Classe des valeurs : tri décroissant puis nom (fr). Rang « compétition »
 * (1, 1, 3) pour les ex aequo ; les non éligibles passent en fin de liste
 * avec `rank: null`.
 */
export function rankEntries(
  values: Array<{ memberId: string; value: number; eligible: boolean }>,
  people: Record<string, LockerPerson>
): RankEntry[] {
  const byValueThenName = (
    a: { memberId: string; value: number },
    b: { memberId: string; value: number }
  ): number =>
    b.value - a.value ||
    nameOf(people, a.memberId).localeCompare(nameOf(people, b.memberId), "fr");
  const eligible = values.filter((v) => v.eligible).sort(byValueThenName);
  const others = values.filter((v) => !v.eligible).sort(byValueThenName);
  const ranked: RankEntry[] = [];
  eligible.forEach((entry, index) => {
    const previous = ranked[index - 1];
    const rank =
      previous && previous.value === entry.value ? (previous.rank as number) : index + 1;
    ranked.push({ memberId: entry.memberId, value: entry.value, rank });
  });
  for (const entry of others) {
    ranked.push({ memberId: entry.memberId, value: entry.value, rank: null });
  }
  return ranked;
}
