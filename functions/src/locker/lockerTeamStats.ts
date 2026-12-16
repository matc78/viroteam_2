import {
  LOCKER_MIN_CONVOCATIONS,
  LOCKER_WINDOW_DAYS,
  LockerEvent,
  LockerPerson,
  LockerPlayerStats,
  LockerTeamInput,
  RankEntry,
  TeamLockerDoc,
  TeamLockerStaffDoc,
} from "./lockerTypes";
import { computeReactivity } from "./lockerReactivity";

const DAY_MS = 24 * 60 * 60 * 1000;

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

/**
 * Choisit la composition officielle d'un match : la proposition au
 * `updatedAt` le plus récent (les dates nulles passent en dernier).
 * Retourne `null` s'il n'y a aucune proposition.
 */
export function pickOfficialLineup(
  proposals: Array<{ updatedAt: Date | null; memberIds: string[] }>
): string[] | null {
  let best: { updatedAt: Date | null; memberIds: string[] } | null = null;
  for (const proposal of proposals) {
    if (best === null) {
      best = proposal;
    } else if (
      proposal.updatedAt !== null &&
      (best.updatedAt === null || proposal.updatedAt.getTime() > best.updatedAt.getTime())
    ) {
      best = proposal;
    }
  }
  return best === null ? null : best.memberIds;
}

/**
 * Calcule les stats de vestiaire d'une équipe sur les 30 derniers jours.
 * Tous les joueurs actuels ont leurs chiffres dans `players` (un joueur-coach
 * aussi, pour sa carte perso), mais seuls les joueurs hors coachs sont
 * classés ; les sparrings sont exclus des classements convocations et banc. Les compositions sont
 * indexées par id d'événement (matchs seulement). Le document public ne
 * contient les absences que si `team.spicy` est vrai.
 */
export function computeTeamLocker(
  team: LockerTeamInput,
  events: LockerEvent[],
  lineups: Record<string, string[]>,
  now: Date
): { publicDoc: TeamLockerDoc; staffDoc: TeamLockerStaffDoc } {
  const windowStart = new Date(now.getTime() - LOCKER_WINDOW_DAYS * DAY_MS);
  const windowEvents = events
    .filter(
      (e) =>
        e.teamIds.includes(team.teamId) &&
        !e.canceled &&
        !e.allTeams &&
        e.start.getTime() >= windowStart.getTime() &&
        e.start.getTime() < now.getTime()
    )
    .sort((a, b) => a.start.getTime() - b.start.getTime());

  const coaches = new Set(team.coachIds);
  const sparrings = new Set(team.sparringIds);
  const players = [...new Set(team.playerIds)];
  // Un joueur-coach a ses chiffres mais n'entre dans aucun classement.
  const ranked = players.filter((id) => !coaches.has(id));

  const stats: Record<string, LockerPlayerStats> = {};
  const starts: Record<string, number> = {};
  const bench: Record<string, number> = {};
  for (const id of players) {
    let convoked = 0;
    let yes = 0;
    let streak = 0;
    let bestStreak = 0;
    for (const event of windowEvents) {
      if (!event.teamMemberIds.includes(id)) continue;
      convoked += 1;
      if (event.rsvp[id] === "yes") {
        yes += 1;
        streak += 1;
        bestStreak = Math.max(bestStreak, streak);
      } else {
        streak = 0;
      }
    }
    stats[id] = { convoked, yes, streak, bestStreak };
    if (team.spicy) stats[id].absences = convoked - yes;
    starts[id] = 0;
    bench[id] = 0;
  }

  for (const event of windowEvents) {
    const lineup = event.type === "match" ? lineups[event.id] : undefined;
    if (!lineup) continue;
    const lineupSet = new Set(lineup);
    for (const id of ranked) {
      if (lineupSet.has(id)) {
        starts[id] += 1;
      } else if (
        !sparrings.has(id) &&
        event.teamMemberIds.includes(id) &&
        event.rsvp[id] === "yes"
      ) {
        bench[id] += 1;
      }
    }
  }

  const convokedPlayers = ranked.filter((id) => stats[id].convoked > 0);
  const eligible = (id: string): boolean => stats[id].convoked >= LOCKER_MIN_CONVOCATIONS;
  const nonZero = (ids: string[], counts: Record<string, number>): string[] =>
    ids.filter((id) => counts[id] > 0);

  const presence = rankEntries(
    convokedPlayers.map((id) => ({
      memberId: id,
      value: Math.round((stats[id].yes / stats[id].convoked) * 100),
      eligible: eligible(id),
    })),
    team.people
  );
  const convocations = rankEntries(
    nonZero(
      ranked.filter((id) => !sparrings.has(id)),
      Object.fromEntries(ranked.map((id) => [id, stats[id].convoked]))
    ).map((id) => ({ memberId: id, value: stats[id].convoked, eligible: true })),
    team.people
  );
  const streak = rankEntries(
    convokedPlayers.map((id) => ({
      memberId: id,
      value: stats[id].bestStreak,
      eligible: eligible(id),
    })),
    team.people
  );

  const reactivity = computeReactivity(windowEvents, ranked, team.spicy, team.people);
  const trophies: TeamLockerDoc["trophies"] = {
    presence,
    convocations,
    streak,
    quickest: reactivity.quickest,
  };
  if (reactivity.slowest) trophies.slowest = reactivity.slowest;
  if (team.spicy) {
    trophies.absences = rankEntries(
      convokedPlayers.map((id) => ({
        memberId: id,
        value: stats[id].convoked - stats[id].yes,
        eligible: eligible(id),
      })),
      team.people
    );
  }

  const playersDoc: TeamLockerDoc["players"] = {};
  for (const id of players) {
    const person = team.people[id];
    playersDoc[id] = {
      name: person?.name ?? "",
      photoUrl: person?.photoUrl ?? null,
      ...stats[id],
      ...(reactivity.perPlayer[id] ? { reactivity: reactivity.perPlayer[id] } : {}),
    };
  }

  const countRanking = (counts: Record<string, number>, ids: string[]): RankEntry[] =>
    rankEntries(
      nonZero(ids, counts).map((id) => ({ memberId: id, value: counts[id], eligible: true })),
      team.people
    );

  return {
    publicDoc: {
      teamId: team.teamId,
      windowStart,
      windowEnd: now,
      players: playersDoc,
      trophies,
    },
    staffDoc: {
      teamId: team.teamId,
      starts: countRanking(starts, ranked),
      bench: countRanking(
        bench,
        ranked.filter((id) => !sparrings.has(id))
      ),
    },
  };
}
