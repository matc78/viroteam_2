import { rankEntries } from "./lockerRank";
import {
  LOCKER_MIN_CONVOCATIONS,
  LockerEvent,
  LockerPerson,
  LockerPlayerStats,
  RankEntry,
} from "./lockerTypes";

/** Nombre d'entrées du classement « l'anticipateur » quand le mode piquant est coupé. */
const QUICKEST_UNSPICY_LIMIT = 3;

function mean(values: number[]): number {
  return values.reduce((sum, v) => sum + v, 0) / values.length;
}

/**
 * Anticipation des réponses aux convocations d'une équipe. `events` : déjà
 * filtrés sur la fenêtre et l'équipe ; `memberIds` : joueurs classables
 * (coachs exclus).
 *
 * Par convocation, seule compte une réponse actuelle Présent ou Absent (ni
 * « peut-être » ni sans réponse) : avance = début − heure de cette réponse
 * (`answeredAt`, réécrite à chaque changement, donc changer d'avis remet le
 * compteur à l'heure du changement), bornée à 0. Une réponse sans horodatage
 * est ignorée. `quickest` : avance moyenne décroissante, éligible dès 3
 * réponses comptées ; `slowest` : croissante, mode piquant seulement. Hors
 * piquant : `quickest` = 3 premiers classés.
 */
export function computeReactivity(
  events: LockerEvent[],
  memberIds: string[],
  spicy: boolean,
  people: Record<string, LockerPerson> = {}
): {
  perPlayer: Record<string, LockerPlayerStats["reactivity"]>;
  quickest: RankEntry[];
  slowest?: RankEntry[];
} {
  const perPlayer: Record<string, LockerPlayerStats["reactivity"]> = {};
  const averages: Array<{ memberId: string; lead: number; counted: number }> = [];

  for (const id of memberIds) {
    const leads: number[] = [];
    for (const event of events) {
      if (!event.teamMemberIds.includes(id)) continue;
      const answer = event.rsvp[id];
      if (answer !== "yes" && answer !== "no") continue;
      const answeredAt = event.answeredAt[id];
      if (!answeredAt) continue;
      leads.push(Math.max(0, (event.start.getTime() - answeredAt.getTime()) / 1000));
    }
    if (leads.length === 0) continue;
    const avgLeadSec = Math.round(mean(leads));
    perPlayer[id] = { avgLeadSec };
    averages.push({ memberId: id, lead: avgLeadSec, counted: leads.length });
  }

  const entries = (sign: 1 | -1): RankEntry[] =>
    rankEntries(
      averages.map((a) => ({
        memberId: a.memberId,
        value: sign * a.lead,
        eligible: a.counted >= LOCKER_MIN_CONVOCATIONS,
      })),
      people
    ).map((e) => ({ ...e, value: sign * e.value }));

  const quickestAll = entries(1);
  if (!spicy) {
    const quickest = quickestAll
      .filter((e) => e.rank !== null)
      .slice(0, QUICKEST_UNSPICY_LIMIT);
    return { perPlayer, quickest };
  }
  // Valeur négée pour le tri croissant (rankEntries trie par valeur décroissante).
  return { perPlayer, quickest: quickestAll, slowest: entries(-1) };
}
