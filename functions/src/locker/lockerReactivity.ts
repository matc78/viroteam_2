import { rankEntries } from "./lockerRank";
import {
  LOCKER_MIN_CONVOCATIONS,
  LockerEvent,
  LockerPerson,
  LockerPlayerStats,
  RankEntry,
} from "./lockerTypes";

/** Nombre d'entrées du classement « le plus rapide » quand le mode piquant est coupé. */
const QUICKEST_UNSPICY_LIMIT = 3;

function median(values: number[]): number {
  const sorted = [...values].sort((a, b) => a - b);
  const middle = Math.floor(sorted.length / 2);
  return sorted.length % 2 === 1 ? sorted[middle] : (sorted[middle - 1] + sorted[middle]) / 2;
}

function mean(values: number[]): number {
  return values.reduce((sum, v) => sum + v, 0) / values.length;
}

/**
 * Réactivité aux convocations d'une équipe. `events` : déjà filtrés sur la
 * fenêtre et l'équipe ; `memberIds` : joueurs classables (coachs exclus).
 *
 * Par convocation (événement avec `createdAt` strictement avant le début) :
 * délai = première réponse − création (borné à 0), ou début − création sans
 * réponse (borné à [0, début − création]) ; avance = début − première
 * réponse (bornée à 0). Une réponse sans horodatage
 * est ignorée (ni délai ni avance). Les événements sans `createdAt` sont
 * ignorés. `quickest` : délai médian croissant, éligible dès 3 convocations
 * comptées ; `slowest` : décroissant, mode piquant seulement. Hors piquant :
 * `quickest` = 3 premiers classés, et `reactivity` ne porte que `avgLeadSec`,
 * plus `medianDelaySec` pour ces 3 premiers (jamais `unanswered`).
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
  const medians: Array<{ memberId: string; median: number; counted: number }> = [];

  for (const id of memberIds) {
    const delays: number[] = [];
    const leads: number[] = [];
    let unanswered = 0;
    for (const event of events) {
      if (!event.teamMemberIds.includes(id)) continue;
      const created = event.createdAt;
      if (created === null || created.getTime() >= event.start.getTime()) continue;
      const answered = event.rsvp[id] !== undefined && event.rsvp[id] !== "none";
      if (!answered) {
        delays.push((event.start.getTime() - created.getTime()) / 1000);
        unanswered += 1;
        continue;
      }
      const first = event.firstRsvpAt[id];
      if (!first) continue;
      const window = (event.start.getTime() - created.getTime()) / 1000;
      // Délai borné à [0, début − création] ; une réponse après le début a une avance de 0.
      delays.push(Math.min(Math.max(0, (first.getTime() - created.getTime()) / 1000), window));
      leads.push(Math.max(0, (event.start.getTime() - first.getTime()) / 1000));
    }
    if (delays.length === 0) continue;
    const medianDelaySec = Math.round(median(delays));
    const avgLeadSec = leads.length === 0 ? null : Math.round(mean(leads));
    perPlayer[id] = spicy ? { medianDelaySec, avgLeadSec, unanswered } : { avgLeadSec };
    medians.push({ memberId: id, median: medianDelaySec, counted: delays.length });
  }

  const entries = (sign: 1 | -1): RankEntry[] =>
    rankEntries(
      medians.map((m) => ({
        memberId: m.memberId,
        value: sign * m.median,
        eligible: m.counted >= LOCKER_MIN_CONVOCATIONS,
      })),
      people
    ).map((e) => ({ ...e, value: sign * e.value }));

  // Valeur négée pour le tri croissant (rankEntries trie par valeur décroissante).
  const quickestAll = entries(-1);
  if (!spicy) {
    const quickest = quickestAll
      .filter((e) => e.rank !== null)
      .slice(0, QUICKEST_UNSPICY_LIMIT);
    // Le podium publie son délai médian (ce qui le classe), jamais les autres.
    for (const entry of quickest) {
      perPlayer[entry.memberId] = {
        medianDelaySec: entry.value,
        avgLeadSec: perPlayer[entry.memberId]?.avgLeadSec ?? null,
      };
    }
    return { perPlayer, quickest };
  }
  return { perPlayer, quickest: quickestAll, slowest: entries(1) };
}
