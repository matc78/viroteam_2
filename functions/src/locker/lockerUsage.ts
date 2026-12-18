import { rankEntries } from "./lockerRank";
import { LockerPerson, RankEntry, UsageDay } from "./lockerTypes";
import { memberHasUnder15Team } from "./youthTeamCategory";

/** Plafonds d'un jour, mêmes bornes que les règles de `usageDays`. */
const MAX_SECONDS_PER_DAY = 86_400;
const MAX_OPENS_PER_DAY = 500;
/** En dessous de 2 membres ayant opté, personne à comparer : « Rejoins la course ». */
const MIN_OPTED_FOR_TROPHIES = 2;

function clampCount(value: number, max: number): number {
  return Number.isFinite(value) ? Math.min(Math.max(0, Math.floor(value)), max) : 0;
}

/**
 * Usage de l'app d'une équipe sur la fenêtre. `days` : jours lus par membre ;
 * `eligibleIds` : membres ayant opté et hors moins de 15 ans (les autres sont
 * ignorés même s'ils ont des jours). Chaque jour est borné (86 400 s, 500
 * ouvertures) ; un membre n'a de chiffres qu'avec au moins 1 jour mesuré.
 * Tous ceux qui ont des chiffres sont classés (pas de seuil de
 * convocations). `optedCount` = nombre d'éligibles ; sous 2, `mostTime` et
 * `mostOpens` sont vides.
 */
export function computeUsage(
  days: Record<string, UsageDay[]>,
  eligibleIds: string[],
  people: Record<string, LockerPerson> = {}
): {
  perPlayer: Record<string, UsageDay>;
  mostTime: RankEntry[];
  mostOpens: RankEntry[];
  optedCount: number;
} {
  const eligible = [...new Set(eligibleIds)];
  const perPlayer: Record<string, UsageDay> = {};
  for (const id of eligible) {
    let seconds = 0;
    let opens = 0;
    let measuredDays = 0;
    for (const day of days[id] ?? []) {
      const daySeconds = clampCount(day.seconds, MAX_SECONDS_PER_DAY);
      const dayOpens = clampCount(day.opens, MAX_OPENS_PER_DAY);
      if (daySeconds === 0 && dayOpens === 0) continue;
      seconds += daySeconds;
      opens += dayOpens;
      measuredDays += 1;
    }
    if (measuredDays > 0) perPlayer[id] = { seconds, opens };
  }

  const optedCount = eligible.length;
  if (optedCount < MIN_OPTED_FOR_TROPHIES) {
    return { perPlayer, mostTime: [], mostOpens: [], optedCount };
  }
  const ranking = (field: keyof UsageDay): RankEntry[] =>
    rankEntries(
      Object.entries(perPlayer).map(([memberId, usage]) => ({
        memberId,
        value: usage[field],
        eligible: true,
      })),
      people
    );
  return { perPlayer, mostTime: ranking("seconds"), mostOpens: ranking("opens"), optedCount };
}

/**
 * Membres exclus de l'usage : joueurs ou coachs (`playerIds` / `coachIds`)
 * d'au moins une équipe moins de 15 ans du club — même détection que l'app
 * (`myHasUnder15TeamProvider` sur les équipes où le membre joue ou coache),
 * selon `sport`.
 */
export function under15MemberIds(
  teams: Array<{ playerIds: string[]; coachIds: string[]; category: string | null }>,
  sport: string | null
): Set<string> {
  const under15 = new Set<string>();
  for (const team of teams) {
    if (!memberHasUnder15Team({ teams: [team], sport })) continue;
    for (const id of [...team.playerIds, ...team.coachIds]) under15.add(id);
  }
  return under15;
}

/**
 * Membres éligibles à l'usage : fiche liée à un compte (`accountUidByMember`)
 * dont le compte a opté (`optedUids`), hors moins de 15 ans (`under15`).
 */
export function usageEligibleMemberIds(
  memberIds: string[],
  accountUidByMember: Record<string, string>,
  optedUids: Set<string>,
  under15: Set<string>
): string[] {
  return [...new Set(memberIds)].filter((id) => {
    const uid = accountUidByMember[id];
    return uid !== undefined && optedUids.has(uid) && !under15.has(id);
  });
}
