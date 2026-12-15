import { Timestamp } from "firebase/firestore";
import { Fields } from "@/lib/firebase/constants";

/** Plus grande clé de case acceptée à la lecture (XV de rugby). */
export const LINEUP_MAX_SLOT_KEY = 15;

/**
 * Placement d'une compo : membres par case (zones 1..6 au volley, postes
 * 1..N de la formation ailleurs), libéro (volley) et formation (hors volley).
 * `formationId` à `null` = formation par défaut du sport.
 */
export type LineupSlots = {
  zones: Record<number, string>;
  liberoId: string | null;
  formationId: string | null;
};

/** Compo vide. */
export const EMPTY_LINEUP_SLOTS: LineupSlots = {
  zones: {},
  liberoId: null,
  formationId: null,
};

/** Tous les membres placés, libéro compris. */
export function lineupMemberIds(slots: LineupSlots): Set<string> {
  const ids = new Set<string>(Object.values(slots.zones));
  if (slots.liberoId) ids.add(slots.liberoId);
  return ids;
}

/** `true` si personne n'est placé (la formation n'est pas prise en compte). */
export function isLineupEmpty(slots: LineupSlots): boolean {
  return Object.keys(slots.zones).length === 0 && slots.liberoId === null;
}

/**
 * Nombre de cases remplies parmi les `slotCount` premières (les clés de case
 * au-delà, laissées par une formation plus grande, ne comptent pas).
 */
export function lineupFilledCount(slots: LineupSlots, slotCount: number): number {
  return Object.keys(slots.zones).filter((zone) => Number(zone) <= slotCount).length;
}

/** Infos d'affichage d'un membre sur le plateau (terrain et banc). */
export type LineupBoardPlayer = {
  /** Initiales dans la pastille. */
  initials: string;
  /** Prénom (sous le jeton, libellé dense du banc). */
  firstName: string;
  /** Nom de famille (libellé dense du banc, peut être vide). */
  lastName: string;
  /** Nom complet lu par le lecteur d'écran. */
  fullName: string;
};

/** Égalité structurelle de deux placements. */
export function lineupSlotsEqual(a: LineupSlots, b: LineupSlots): boolean {
  if (a.liberoId !== b.liberoId || a.formationId !== b.formationId) {
    return false;
  }
  const keysA = Object.keys(a.zones);
  if (keysA.length !== Object.keys(b.zones).length) return false;
  return keysA.every((key) => a.zones[Number(key)] === b.zones[Number(key)]);
}

/**
 * Lit `slots`, `liberoId` et `formation` ; ignore les cases hors
 * 1..{@link LINEUP_MAX_SLOT_KEY} et les valeurs qui ne sont pas des ids non vides.
 */
export function parseLineupSlots(data: Record<string, unknown>): LineupSlots {
  const raw = data[Fields.slots];
  const zones: Record<number, string> = {};
  if (raw && typeof raw === "object") {
    for (const [key, value] of Object.entries(raw)) {
      const zone = Number(key);
      if (
        Number.isInteger(zone) &&
        zone >= 1 &&
        zone <= LINEUP_MAX_SLOT_KEY &&
        typeof value === "string" &&
        value !== ""
      ) {
        zones[zone] = value;
      }
    }
  }
  const libero = data[Fields.liberoId];
  const formation = data[Fields.formation];
  return {
    zones,
    liberoId: typeof libero === "string" && libero !== "" ? libero : null,
    formationId:
      typeof formation === "string" && formation !== "" ? formation : null,
  };
}

/**
 * Champs Firestore `slots` (clés `"1"`..`"N"`), `liberoId` et `formation`
 * (`null` si absents).
 */
export function lineupSlotsToFirestore(slots: LineupSlots): {
  slots: Record<string, string>;
  liberoId: string | null;
  formation: string | null;
} {
  const out: Record<string, string> = {};
  for (const [key, value] of Object.entries(slots.zones)) out[key] = value;
  return { slots: out, liberoId: slots.liberoId, formation: slots.formationId };
}

/** Compo enregistrée dans la bibliothèque d'une équipe (`teams/{teamId}/lineups/{lineupId}`). */
export type SavedLineup = {
  id: string;
  name: string;
  /** Nom normalisé (minuscules, espaces réduits) pour détecter les doublons. */
  nameKey: string;
  slots: LineupSlots;
  updatedAt: Date | null;
};

/**
 * Compo proposée par un coach pour un match de son équipe
 * (`coachProposals/{coachUid}`). Chaque coach a la sienne ; aucune ne fait foi.
 */
export type MatchLineup = {
  /** Uid du coach auteur (id du document). */
  coachUid: string;
  slots: LineupSlots;
  /** Compo enregistrée dont le coach est parti, si applicable. */
  sourceLineupId: string | null;
  sourceLineupName: string | null;
  /** Date de la dernière soumission (`null` tant que le serveur n'a pas résolu l'horodatage). */
  submittedAt: Date | null;
};

function dateOrNull(value: unknown): Date | null {
  return value instanceof Timestamp ? value.toDate() : null;
}

function stringOrNull(value: unknown): string | null {
  return typeof value === "string" ? value : null;
}

/** Lit un document `lineups/{lineupId}`. */
export function parseSavedLineup(
  id: string,
  data: Record<string, unknown>,
): SavedLineup {
  return {
    id,
    name: typeof data[Fields.name] === "string" ? (data[Fields.name] as string) : "",
    nameKey:
      typeof data[Fields.nameKey] === "string"
        ? (data[Fields.nameKey] as string)
        : "",
    slots: parseLineupSlots(data),
    updatedAt: dateOrNull(data[Fields.updatedAt]),
  };
}

/** Lit un document `coachProposals/{coachUid}`. */
export function parseMatchLineup(
  coachUid: string,
  data: Record<string, unknown>,
): MatchLineup {
  return {
    coachUid,
    slots: parseLineupSlots(data),
    sourceLineupId: stringOrNull(data[Fields.sourceLineupId]),
    sourceLineupName: stringOrNull(data[Fields.sourceLineupName]),
    submittedAt: dateOrNull(data[Fields.updatedAt]),
  };
}
