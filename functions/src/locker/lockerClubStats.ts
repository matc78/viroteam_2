import {
  LOCKER_MIN_CONVOCATIONS,
  LOCKER_WINDOW_DAYS,
  LockerEvent,
  LockerPerson,
  RankEntry,
  TeamLockerDoc,
} from "./lockerTypes";
import { rankEntries } from "./lockerTeamStats";

const DAY_MS = 24 * 60 * 60 * 1000;

export interface ClubLockerTeam {
  teamId: string;
  name: string;
  rosterSize: number;
  /** Coachs de l'équipe : jamais classés (comme dans les trophées d'équipe). */
  coachIds: string[];
  publicDoc: TeamLockerDoc;
}

/** Joueurs classables d'une équipe : ceux du document public, hors coachs. */
function rankedPlayers(team: ClubLockerTeam): Array<[string, TeamLockerDoc["players"][string]]> {
  const coaches = new Set(team.coachIds);
  return Object.entries(team.publicDoc.players).filter(([id]) => !coaches.has(id));
}

export interface ClubLockerDoc {
  windowStart: Date;
  windowEnd: Date;
  teams: Record<string, { name: string }>;
  people: Record<string, LockerPerson & { teamName: string }>;
  trophies: {
    teamPresence: RankEntry[];
    teamAbsence: RankEntry[];
    teamWinStreak: RankEntry[];
    tribe: RankEntry[];
    pillar: RankEntry[];
  };
}

/** Victoire = score favorable ou forfait adverse (un nul ou une défaite n'en est pas une). */
function isWin(score: NonNullable<LockerEvent["score"]>): boolean {
  return score.forfeitByThem || score.us > score.them;
}

/**
 * Calcule les trophées « Club » du vestiaire sur les 30 derniers jours.
 * Dans les classements d'équipe, `memberId` porte l'id d'équipe. La présence
 * d'équipe agrège les joueurs des documents publics
 * (hors coachs, comme le pilier) ; la série de victoires
 * vient des matchs scorés ; le pilier cumule les convocations d'un membre
 * de plusieurs équipes en ne comptant chaque événement qu'une fois.
 */
export function computeClubLocker(
  teams: ClubLockerTeam[],
  events: LockerEvent[],
  now: Date
): ClubLockerDoc {
  const windowStart = new Date(now.getTime() - LOCKER_WINDOW_DAYS * DAY_MS);
  const windowEvents = events
    .filter(
      (e) =>
        !e.canceled &&
        e.start.getTime() >= windowStart.getTime() &&
        e.start.getTime() < now.getTime()
    )
    .sort((a, b) => b.start.getTime() - a.start.getTime());

  const teamNames: Record<string, LockerPerson> = {};
  const teamsDoc: ClubLockerDoc["teams"] = {};
  for (const team of teams) {
    teamNames[team.teamId] = { name: team.name, photoUrl: null };
    teamsDoc[team.teamId] = { name: team.name };
  }

  const presenceValues = teams.map((team) => {
    let yes = 0;
    let convoked = 0;
    for (const [, player] of rankedPlayers(team)) {
      yes += player.yes;
      convoked += player.convoked;
    }
    const value = convoked > 0 ? Math.round((yes / convoked) * 100) : 0;
    return {
      memberId: team.teamId,
      value,
      convoked,
      eligible: convoked >= LOCKER_MIN_CONVOCATIONS,
    };
  });
  const teamPresence = rankEntries(
    presenceValues.filter((v) => v.convoked > 0),
    teamNames
  );
  const teamAbsence = rankEntries(
    presenceValues
      .filter((v) => v.convoked > 0)
      .map((v) => ({ ...v, value: 100 - v.value })),
    teamNames
  );

  const teamWinStreak = rankEntries(
    teams
      .map((team) => {
        let streak = 0;
        for (const event of windowEvents) {
          if (event.type !== "match" || event.score === null) continue;
          if (!event.teamIds.includes(team.teamId)) continue;
          if (!isWin(event.score)) break;
          streak += 1;
        }
        return { memberId: team.teamId, value: streak, eligible: true };
      })
      .filter((v) => v.value > 0),
    teamNames
  );

  const tribe = rankEntries(
    teams.map((team) => ({ memberId: team.teamId, value: team.rosterSize, eligible: true })),
    teamNames
  );

  // Joueurs de toutes les équipes (hors coachs de l'équipe) : identité depuis
  // la première équipe où ils jouent.
  const people: ClubLockerDoc["people"] = {};
  for (const team of teams) {
    for (const [memberId, player] of rankedPlayers(team)) {
      if (people[memberId]) continue;
      people[memberId] = {
        name: player.name,
        photoUrl: player.photoUrl,
        teamName: team.name,
      };
    }
  }

  const pillar = rankEntries(
    Object.keys(people).flatMap((memberId) => {
      let convoked = 0;
      let yes = 0;
      for (const event of windowEvents) {
        if (event.allTeams || !event.teamMemberIds.includes(memberId)) continue;
        convoked += 1;
        if (event.rsvp[memberId] === "yes") yes += 1;
      }
      if (convoked === 0) return [];
      return [
        {
          memberId,
          value: Math.round((yes / convoked) * 100),
          eligible: convoked >= LOCKER_MIN_CONVOCATIONS,
        },
      ];
    }),
    people
  );

  return {
    windowStart,
    windowEnd: now,
    teams: teamsDoc,
    people,
    trophies: { teamPresence, teamAbsence, teamWinStreak, tribe, pillar },
  };
}
