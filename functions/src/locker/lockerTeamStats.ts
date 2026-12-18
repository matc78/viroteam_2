import { rankEntries } from "./lockerRank";
import {
  LOCKER_MIN_CONVOCATIONS,
  LOCKER_WINDOW_DAYS,
  LockerEvent,
  LockerPlayerStats,
  LockerTeamInput,
  RankEntry,
  TeamLockerDoc,
  TeamLockerStaffDoc,
} from "./lockerTypes";
import { computeReactivity } from "./lockerReactivity";
import { computeUsage } from "./lockerUsage";

const DAY_MS = 24 * 60 * 60 * 1000;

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
 * contient les absences, et le document staff le banc, que si `team.spicy`
 * est vrai. L'usage de l'app
 * (`team.usage`) ne porte que sur les joueurs classables éligibles.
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
  // Usage : seuls les joueurs classables ayant opté (hors moins de 15 ans).
  const rankedSet = new Set(ranked);
  const usage = computeUsage(
    team.usage?.days ?? {},
    (team.usage?.eligibleIds ?? []).filter((id) => rankedSet.has(id)),
    team.people
  );
  trophies.mostTime = usage.mostTime;
  trophies.mostOpens = usage.mostOpens;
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
      ...(usage.perPlayer[id] ? { usage: usage.perPlayer[id] } : {}),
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
      usageOptedCount: usage.optedCount,
    },
    staffDoc: {
      teamId: team.teamId,
      starts: countRanking(starts, ranked),
      // Le roi du banc est piquant, comme le fantôme : absent hors mode piquant.
      ...(team.spicy
        ? {
            bench: countRanking(
              bench,
              ranked.filter((id) => !sparrings.has(id))
            ),
          }
        : {}),
    },
  };
}
