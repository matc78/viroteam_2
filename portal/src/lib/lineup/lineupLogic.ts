import type { ClubEventView } from "@/lib/firebase/eventService";
import { lineupSportFor } from "./lineupFormations";
import { lineupMemberIds, type LineupSlots, type SavedLineup } from "./lineupTypes";

/** Statut d'un joueur pour l'affichage et le tri d'une compo de match. */
export type LineupPlayerStatus = "present" | "maybe" | "unanswered" | "absent" | "notConvoked";

/** Destination d'un placement : case (zone ou poste), libéro ou banc. */
export type LineupSpot =
  | { kind: "zone"; zone: number }
  | { kind: "libero" }
  | { kind: "bench" };

/** Partie d'un événement utile à la compo (convocation et RSVP). */
export type LineupEvent = Pick<ClubEventView, "teamMemberIds" | "excludedMemberIds" | "rsvpByMemberId">;

/**
 * Statut de `memberId` pour `event` : non convoqué (hors `teamMemberIds` ou
 * exclu), sinon selon le RSVP (réponse absente ou inconnue = sans réponse).
 */
export function lineupPlayerStatus(event: LineupEvent, memberId: string): LineupPlayerStatus {
  if (!event.teamMemberIds.includes(memberId) || event.excludedMemberIds.includes(memberId)) {
    return "notConvoked";
  }
  switch (event.rsvpByMemberId[memberId]) {
    case "yes":
      return "present";
    case "maybe":
      return "maybe";
    case "no":
      return "absent";
    default:
      return "unanswered";
  }
}

const BENCH_SORT_RANK: Record<LineupPlayerStatus, number> = {
  present: 0,
  maybe: 1,
  unanswered: 2,
  absent: 3,
  notConvoked: 4,
};

/**
 * Ids des convoqués non placés dans `placed`, triés present → maybe →
 * unanswered → absent (ordre de `teamMemberIds` à statut égal).
 */
export function lineupBenchIds(event: LineupEvent, placed: LineupSlots): string[] {
  const placedIds = lineupMemberIds(placed);
  return event.teamMemberIds
    .filter((id) => !event.excludedMemberIds.includes(id) && !placedIds.has(id))
    .map((id, index) => ({ id, index, rank: BENCH_SORT_RANK[lineupPlayerStatus(event, id)] }))
    .sort((left, right) => left.rank - right.rank || left.index - right.index)
    .map((entry) => entry.id);
}

/** Place actuelle de `memberId` dans `slots`, ou `null` s'il est au banc. */
export function lineupSpotOf(slots: LineupSlots, memberId: string): LineupSpot | null {
  for (const [zone, id] of Object.entries(slots.zones)) {
    if (id === memberId) return { kind: "zone", zone: Number(zone) };
  }
  if (slots.liberoId === memberId) return { kind: "libero" };
  return null;
}

function removeMember(slots: LineupSlots, memberId: string): LineupSlots {
  const zones: Record<number, string> = {};
  for (const [zone, id] of Object.entries(slots.zones)) {
    if (id !== memberId) zones[Number(zone)] = id;
  }
  return {
    zones,
    liberoId: slots.liberoId === memberId ? null : slots.liberoId,
    formationId: slots.formationId,
  };
}

function occupantOf(slots: LineupSlots, spot: LineupSpot): string | null {
  switch (spot.kind) {
    case "zone":
      return slots.zones[spot.zone] ?? null;
    case "libero":
      return slots.liberoId;
    case "bench":
      return null;
  }
}

function setOnSpot(slots: LineupSlots, memberId: string, spot: LineupSpot): LineupSlots {
  switch (spot.kind) {
    case "zone":
      return { ...slots, zones: { ...slots.zones, [spot.zone]: memberId } };
    case "libero":
      return { ...slots, liberoId: memberId };
    case "bench":
      return slots;
  }
}

/**
 * Place `memberId` sur `to` : retire sa place actuelle ; si `to` est occupé et
 * que `memberId` venait d'une case, échange ; s'il venait du banc, l'occupant
 * retourne au banc ; `bench` = retrait. Ne modifie pas `slots`.
 */
export function placePlayer(slots: LineupSlots, memberId: string, to: LineupSpot): LineupSlots {
  const from = lineupSpotOf(slots, memberId);
  const other = occupantOf(slots, to);

  let next = removeMember(slots, memberId);
  if (to.kind === "bench") return next;

  if (other !== null && other !== memberId) {
    next = removeMember(next, other);
    if (from !== null) next = setOnSpot(next, other, from);
  }
  return setOnSpot(next, memberId, to);
}

/**
 * Charge `saved` en ne gardant que les membres encore convoqués (absents
 * inclus). Retourne les placements filtrés et le nombre de cases retirées
 * (`emptied`, libéro compris).
 */
export function loadSavedLineup(
  saved: SavedLineup,
  event: LineupEvent,
): { slots: LineupSlots; emptied: number } {
  const zones: Record<number, string> = {};
  let emptied = 0;
  for (const [zone, id] of Object.entries(saved.slots.zones)) {
    if (lineupPlayerStatus(event, id) === "notConvoked") emptied++;
    else zones[Number(zone)] = id;
  }
  let liberoId = saved.slots.liberoId;
  if (liberoId !== null && lineupPlayerStatus(event, liberoId) === "notConvoked") {
    emptied++;
    liberoId = null;
  }
  return { slots: { zones, liberoId, formationId: saved.slots.formationId }, emptied };
}

/**
 * Compte les titulaires à risque : `unavailable` = absent + non convoqué,
 * `unconfirmed` = peut-être + sans réponse.
 */
export function lineupWarnings(
  slots: LineupSlots,
  event: LineupEvent,
): { unavailable: number; unconfirmed: number } {
  let unavailable = 0;
  let unconfirmed = 0;
  for (const memberId of lineupMemberIds(slots)) {
    switch (lineupPlayerStatus(event, memberId)) {
      case "absent":
      case "notConvoked":
        unavailable++;
        break;
      case "maybe":
      case "unanswered":
        unconfirmed++;
        break;
      case "present":
        break;
    }
  }
  return { unavailable, unconfirmed };
}

/** Normalise un nom de compo : trim, minuscules, espaces multiples → un espace. */
export function lineupNameKey(name: string): string {
  return name.trim().toLowerCase().replace(/\s+/g, " ");
}

/** `true` si `sport` désigne le volleyball (même normalisation que `lineupSportFor`). */
export function isVolleyballSport(sport: string): boolean {
  return lineupSportFor(sport) === "volleyball";
}

/**
 * Découpe prénom / nom pour le libellé dense du banc. Utilise `firstName` /
 * `lastName` s'ils sont renseignés (sans retomber sur `displayName`, qui
 * doublerait un nom seul) ; sinon découpe `displayName` ; si tout est vide,
 * `fallbackFirstName`.
 */
export function benchDisplayNameParts(input: {
  firstName?: string | null;
  lastName?: string | null;
  displayName?: string | null;
  fallbackFirstName: string;
}): { firstName: string; lastName: string } {
  const first = input.firstName?.trim() ?? "";
  const last = input.lastName?.trim() ?? "";
  if (first !== "" || last !== "") return { firstName: first, lastName: last };
  const display = input.displayName?.trim() ?? "";
  if (display === "") return { firstName: input.fallbackFirstName, lastName: "" };
  const [head, ...rest] = display.split(/\s+/);
  return { firstName: head, lastName: rest.join(" ") };
}

/** Tronque `text` avec « … » pour tenir dans `maxChars` caractères. */
function ellipsisToFit(text: string, maxChars: number): string {
  if (text === "") return "";
  if (text.length <= maxChars) return text;
  for (let keep = text.length - 1; keep >= 1; keep--) {
    const candidate = `${text.slice(0, keep)}…`;
    if (candidate.length <= maxChars) return candidate;
  }
  return "…";
}

/**
 * Libellé banc dense : « Prénom Nom » si ça tient, sinon « Prénom No. »
 * (autant de lettres du nom que possible + point) ; si même le prénom
 * déborde, ajoute une ellipsis.
 *
 * Écart avec l'app : Flutter mesure la largeur du texte (`TextPainter`) ; le
 * portail compte des caractères (`maxChars`), le CSS faisant le reste.
 */
export function formatBenchDisplayName(input: {
  firstName: string;
  lastName: string;
  maxChars: number;
}): string {
  const first = input.firstName.trim();
  const last = input.lastName.trim();
  const { maxChars } = input;
  if (first === "" && last === "") return "";
  if (last === "") return ellipsisToFit(first, maxChars);
  if (first === "") return ellipsisToFit(last, maxChars);

  const full = `${first} ${last}`;
  if (full.length <= maxChars) return full;

  for (let keep = last.length - 1; keep >= 1; keep--) {
    const candidate = `${first} ${last.slice(0, keep)}.`;
    if (candidate.length <= maxChars) return candidate;
  }
  return ellipsisToFit(first, maxChars);
}

/**
 * Applique `formationId` à `slots` : les joueurs gardent leur numéro de case,
 * ceux dont la case n'existe plus (`slotCount` plus petit) retournent au banc.
 * Retourne aussi le nombre de joueurs renvoyés au banc.
 */
export function applyLineupFormation(
  slots: LineupSlots,
  input: { formationId: string; slotCount: number },
): { slots: LineupSlots; benched: number } {
  const zones: Record<number, string> = {};
  let benched = 0;
  for (const [zone, id] of Object.entries(slots.zones)) {
    if (Number(zone) <= input.slotCount) zones[Number(zone)] = id;
    else benched++;
  }
  return {
    slots: { zones, liberoId: slots.liberoId, formationId: input.formationId },
    benched,
  };
}
