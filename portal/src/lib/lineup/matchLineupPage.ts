import { lineupCopy } from "@/lib/copy/lineupCopy";
import type { ClubEventView } from "@/lib/firebase/eventService";
import type { ClubMemberRecord } from "@/lib/firebase/memberService";
import { canOpenMatchLineup } from "./lineupAccess";
import {
  formationSlotCount,
  resolveLineupFormation,
  type LineupFormation,
  type LineupSport,
} from "./lineupFormations";
import { benchDisplayNameParts } from "./lineupLogic";
import {
  isLineupEmpty,
  lineupFilledCount,
  lineupSlotsEqual,
  type LineupBoardPlayer,
  type LineupSlots,
} from "./lineupTypes";

/**
 * Destination interne d'un lien cliqué depuis la page Compo, ou `null` si le
 * clic ne quitte pas la page (autre origine, ancre seule, même URL) : seuls
 * ces départs déclenchent la confirmation de sortie.
 */
export function lineupLeaveDestination(href: string, currentUrl: string): string | null {
  let target: URL;
  let current: URL;
  try {
    current = new URL(currentUrl);
    target = new URL(href, current);
  } catch {
    return null;
  }
  if (target.origin !== current.origin) return null;
  if (target.pathname === current.pathname && target.search === current.search) return null;
  return `${target.pathname}${target.search}${target.hash}`;
}

/**
 * `true` si ma compo diffère de celle soumise (ou, jamais soumise, si au
 * moins un joueur est placé) : le bouton Soumettre / Mettre à jour n'est
 * actif qu'à cette condition. Revenir à la compo soumise le regrise.
 */
export function lineupHasChanges(slots: LineupSlots, submittedSlots: LineupSlots | null): boolean {
  return submittedSlots === null ? !isLineupEmpty(slots) : !lineupSlotsEqual(slots, submittedSlots);
}

/** Champs d'une fiche utiles à la compo (noms, compte lié). */
export type LineupMemberSource = Pick<
  ClubMemberRecord,
  "memberId" | "firstName" | "lastName" | "displayName" | "accountUid"
>;

/** Match et équipe visés par `/lineup?event=…&team=…`. */
export type MatchLineupTarget = { eventId: string; teamId: string };

/** Lit `event` et `team` du lien ; `null` si l'un manque ou est vide. */
export function parseMatchLineupTarget(params: Pick<URLSearchParams, "get">): MatchLineupTarget | null {
  const eventId = params.get("event")?.trim() ?? "";
  const teamId = params.get("team")?.trim() ?? "";
  return eventId === "" || teamId === "" ? null : { eventId, teamId };
}

/** Issue du contrôle d'accès à la compo d'un match. */
export type MatchLineupAccess = "allowed" | "notFound" | "denied";

/**
 * Accès à la compo : match introuvable, refusé (pas coach de l'équipe,
 * entraînement, multi-équipes, sport sans compo, équipe du lien différente
 * de celle du match), ou autorisé. Seul « allowed » autorise une lecture
 * des propositions et de la bibliothèque.
 */
export function matchLineupAccess(input: {
  event: Pick<ClubEventView, "type" | "teamIds" | "allTeams"> | null;
  teamId: string;
  coachTeamIds: ReadonlySet<string>;
  clubSport: string | null | undefined;
}): MatchLineupAccess {
  const { event } = input;
  if (event === null) return "notFound";
  if (event.teamIds[0] !== input.teamId) return "denied";
  return canOpenMatchLineup(event, input.coachTeamIds, input.clubSport) ? "allowed" : "denied";
}

/** État d'affichage de l'écran de compo. */
export type MatchLineupPhase = "loading" | "error" | "notFound" | "denied" | "ready";

/**
 * État de l'écran dérivé du match suivi en direct (`undefined` tant que la
 * première valeur n'est pas arrivée, `null` s'il est absent ou annulé) :
 * l'accès est réévalué à chaque valeur ; fiches et propositions ne sont
 * attendues qu'une fois l'accès accordé. Tant que l'accès du club se charge,
 * aucun verdict (pas de refus provisoire).
 */
export function matchLineupPhase(input: {
  event: Pick<ClubEventView, "type" | "teamIds" | "allTeams"> | null | undefined;
  eventFailed: boolean;
  teamId: string;
  coachTeamIds: ReadonlySet<string>;
  clubSport: string | null | undefined;
  baseLoaded: boolean;
  baseFailed: boolean;
  proposalsLoaded: boolean;
  proposalsFailed: boolean;
  /** Accès du club actif encore en chargement (`coachTeamIds` pas fiable). */
  accessLoading: boolean;
}): MatchLineupPhase {
  if (input.eventFailed) return "error";
  if (input.accessLoading || input.event === undefined) return "loading";
  const access = matchLineupAccess({ ...input, event: input.event });
  if (access !== "allowed") return access;
  if (input.baseFailed || input.proposalsFailed) return "error";
  return input.baseLoaded && input.proposalsLoaded ? "ready" : "loading";
}

/** Nom complet d'une fiche, comme `ClubMember.fullName` (prénom + nom, sinon nom affiché). */
function memberFullName(member: LineupMemberSource): string {
  if (member.firstName !== "" || member.lastName !== "") {
    return `${member.firstName} ${member.lastName}`.trim();
  }
  return member.displayName.trim();
}

/** Initiales d'un nom (premier et dernier mot), comme `ClubMember.initials`. */
export function lineupMemberInitials(fullName: string): string {
  const parts = fullName.trim().split(/\s+/).filter(Boolean);
  if (parts.length === 0) return lineupCopy.unknownMemberInitial;
  if (parts.length === 1) return parts[0].slice(0, 1).toUpperCase();
  return `${parts[0].slice(0, 1)}${parts[parts.length - 1].slice(0, 1)}`.toUpperCase();
}

/** Infos d'affichage du plateau, indexées par id de fiche. */
export function lineupBoardPlayers(members: readonly LineupMemberSource[]): Record<string, LineupBoardPlayer> {
  const players: Record<string, LineupBoardPlayer> = {};
  for (const member of members) {
    const fullName = memberFullName(member);
    const names = benchDisplayNameParts({
      firstName: member.firstName,
      lastName: member.lastName,
      displayName: member.displayName,
      fallbackFirstName: lineupCopy.unknownMemberInitial,
    });
    players[member.memberId] = {
      initials: lineupMemberInitials(fullName),
      firstName: names.firstName,
      lastName: names.lastName,
      fullName: fullName === "" ? lineupCopy.unknownMemberInitial : fullName,
    };
  }
  return players;
}

/**
 * Coachs de l'équipe pouvant soumettre : fiche liée à un compte
 * (`accountUid` = id de la fiche, une seule clé membre ; même filtre que
 * l'app).
 * Libellé : prénom, sinon initiales.
 */
export function lineupTeamCoaches(
  coachIds: readonly string[],
  members: readonly LineupMemberSource[],
): { uid: string; firstName: string }[] {
  const byId = new Map(members.map((member) => [member.memberId, member]));
  const coaches: { uid: string; firstName: string }[] = [];
  for (const coachId of new Set(coachIds)) {
    const member = byId.get(coachId);
    if (member === undefined || member.accountUid !== member.memberId) continue;
    const firstName = benchDisplayNameParts({
      firstName: member.firstName,
      lastName: "",
      displayName: memberFullName(member),
      fallbackFirstName: "",
    }).firstName;
    coaches.push({
      uid: member.memberId,
      firstName: firstName === "" ? lineupMemberInitials(memberFullName(member)) : firstName,
    });
  }
  return coaches;
}

/** Nombre de cases de la formation courante (`null` au volley : zones + libéro). */
export function lineupCurrentSlotCount(sport: LineupSport, formationId: string | null): number | null {
  const formation = resolveLineupFormation(sport, formationId);
  return formation === null ? null : formationSlotCount(formation);
}

/** Nombre de cases de titulaires : celles de la formation, 6 au volley (libéro à part). */
export function lineupStarterSlotCount(formation: LineupFormation | null): number {
  return formation === null ? 6 : formationSlotCount(formation);
}

/** Compteur de cases remplies de la compo affichée et son état « complète ». */
export function lineupFilledBadge(
  slots: LineupSlots,
  formation: LineupFormation | null,
): { label: string; complete: boolean } {
  const total = lineupStarterSlotCount(formation);
  const filled = lineupFilledCount(slots, total);
  return {
    label: lineupCopy.filledBadge(filled, formation === null && slots.liberoId !== null, total),
    complete: filled === total,
  };
}

/** Date d'une soumission pour une phrase (« 12/10 à 13h45 »), comme l'app. */
export function formatLineupSubmittedAt(date: Date): string {
  const month = String(date.getMonth() + 1).padStart(2, "0");
  const minutes = String(date.getMinutes()).padStart(2, "0");
  return `${date.getDate()}/${month} à ${date.getHours()}h${minutes}`;
}
