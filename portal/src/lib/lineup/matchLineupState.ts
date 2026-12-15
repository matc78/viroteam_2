import { lineupCopy } from "@/lib/copy/lineupCopy";
import {
  formationSlotCount,
  resolveLineupFormation,
  type LineupFormation,
  type LineupSport,
} from "./lineupFormations";
import {
  applyLineupFormation,
  lineupPlayerStatus,
  lineupSpotOf,
  lineupWarnings,
  loadSavedLineup,
  placePlayer,
  type LineupEvent,
  type LineupSpot,
} from "./lineupLogic";
import {
  EMPTY_LINEUP_SLOTS,
  isLineupEmpty,
  lineupMemberIds,
  lineupSlotsEqual,
  type LineupSlots,
  type MatchLineup,
  type SavedLineup,
} from "./lineupTypes";

/**
 * Message à afficher après une action : cases vidées (joueurs non convoqués
 * écartés au chargement) ou joueurs renvoyés au banc (changement de
 * formation). Données seulement : la copy vit côté composant.
 */
export type MatchLineupNotice = { kind: "emptied" | "benched"; count: number };

/**
 * État de l'écran de compo : ma compo en cours (slots, sélection, source,
 * dirty), la soumission et l'onglet de coach consulté.
 */
export type MatchLineupState = {
  /** Placement de ma compo (cases + libéro + formation). */
  slots: LineupSlots;
  /** Joueur surligné en attente d'un tap sur une case, ou `null`. */
  selectedId: string | null;
  /** Id de la compo enregistrée dont on est parti, si applicable. */
  sourceLineupId: string | null;
  /** Nom de la compo enregistrée dont on est parti, si applicable. */
  sourceLineupName: string | null;
  /** `true` si modifiée depuis le dernier chargement / la dernière soumission. */
  dirty: boolean;
  /** `true` pendant l'écriture de ma proposition (entre `submitStarted` et sa fin). */
  submitting: boolean;
  /** Coach dont on consulte l'onglet (lecture seule) ; `null` = mon onglet. */
  viewedCoachUid: string | null;
  /** Slots de ma dernière proposition soumise connue, `null` si jamais soumise. */
  submittedSlots: LineupSlots | null;
  /** Message à afficher, `null` sinon (effacé par `dismissNotice`). */
  notice: MatchLineupNotice | null;
};

/**
 * Actions de l'écran de compo. La soumission (écriture Firestore) reste hors
 * du reducer : le hook envoie `submitStarted`, appelle le service, puis
 * `submitSucceeded` (avec les slots écrits) ou `submitFailed`.
 */
export type MatchLineupAction =
  /** Affiche l'onglet de `coachUid` (mon uid = retour sur mon onglet). */
  | { type: "showCoach"; coachUid: string }
  /** Vide le terrain en gardant la formation. */
  | { type: "clear" }
  /** Sélectionne / désélectionne un joueur, ou échange avec la sélection. */
  | { type: "tapPlayer"; memberId: string }
  /** Place le joueur sélectionné sur `spot`. */
  | { type: "tapSpot"; spot: LineupSpot }
  /** Remet le titulaire sélectionné au banc. */
  | { type: "benchSelected" }
  /** Dépose `memberId` sur `spot` (glisser-déposer). */
  | { type: "drop"; memberId: string; spot: LineupSpot }
  /** Le remplaçant prend la place du titulaire, qui retourne au banc. */
  | { type: "swapWithStarter"; benchMemberId: string; starterId: string }
  /** Part de la proposition d'un collègue (non convoqués écartés). */
  | { type: "adoptProposal"; proposal: MatchLineup }
  /** Charge une compo enregistrée (non convoqués écartés). */
  | { type: "loadSaved"; lineup: SavedLineup }
  /** Passe ma compo dans une autre formation. */
  | { type: "setFormation"; formation: LineupFormation }
  /** Nouvelles propositions des coachs du match (temps réel). */
  | { type: "proposalsChanged"; proposals: MatchLineup[] }
  /** Début de l'écriture de ma proposition. */
  | { type: "submitStarted" }
  /** Ma proposition `slots` est écrite. */
  | { type: "submitSucceeded"; slots: LineupSlots }
  /** L'écriture de ma proposition a échoué. */
  | { type: "submitFailed" }
  /** Le message a été affiché. */
  | { type: "dismissNotice" };

/**
 * Contexte du reducer : le match (convocation + RSVP, toujours à jour), mon
 * uid et le nombre de cases de la formation courante (`null` au volley ou
 * sans limite) ; une case au-delà de ce nombre refuse tout placement.
 */
export type MatchLineupContext = {
  event: LineupEvent;
  myUid: string;
  formationSlotCount: number | null;
};

/** État initial : ma proposition soumise (slots + source) si elle existe, sinon compo vide. */
export function initialMatchLineupState(myProposal: MatchLineup | null): MatchLineupState {
  return {
    slots: myProposal?.slots ?? EMPTY_LINEUP_SLOTS,
    selectedId: null,
    sourceLineupId: myProposal?.sourceLineupId ?? null,
    sourceLineupName: myProposal?.sourceLineupName ?? null,
    dirty: false,
    submitting: false,
    viewedCoachUid: null,
    submittedSlots: myProposal?.slots ?? null,
    notice: null,
  };
}

function isAbsent(ctx: MatchLineupContext, memberId: string): boolean {
  return lineupPlayerStatus(ctx.event, memberId) === "absent";
}

/** Place `memberId` sur `spot` (sélection retirée, compo modifiée). */
function place(
  state: MatchLineupState,
  memberId: string,
  spot: LineupSpot,
  ctx: MatchLineupContext,
): MatchLineupState {
  if (spot.kind === "zone" && ctx.formationSlotCount !== null && spot.zone > ctx.formationSlotCount) {
    return state;
  }
  return {
    ...state,
    slots: placePlayer(state.slots, memberId, spot),
    selectedId: null,
    dirty: true,
  };
}

/** Dépose `memberId` sur `spot` ; un absent encore au banc ne peut aller que sur le banc. */
function drop(
  state: MatchLineupState,
  memberId: string,
  spot: LineupSpot,
  ctx: MatchLineupContext,
): MatchLineupState {
  const onCourt = lineupMemberIds(state.slots).has(memberId);
  if (isAbsent(ctx, memberId) && !onCourt && spot.kind !== "bench") return state;
  return place(state, memberId, spot, ctx);
}

/**
 * Sélection / échange au tap : re-tap = désélection ; absent au banc non
 * sélectionnable ; avec une sélection, si l'un des deux est titulaire ils
 * échangent leurs places, sinon la sélection change.
 */
function tapPlayer(state: MatchLineupState, memberId: string, ctx: MatchLineupContext): MatchLineupState {
  const { selectedId } = state;
  if (selectedId === memberId) return { ...state, selectedId: null };
  const tappedSpot = lineupSpotOf(state.slots, memberId);
  if (tappedSpot === null && isAbsent(ctx, memberId)) return state;
  if (selectedId !== null) {
    if (tappedSpot !== null) return place(state, selectedId, tappedSpot, ctx);
    const selectedSpot = lineupSpotOf(state.slots, selectedId);
    if (selectedSpot !== null) return place(state, memberId, selectedSpot, ctx);
  }
  return { ...state, selectedId: memberId };
}

/**
 * Nouvelle compo de départ chargée (`slots` déjà filtrés) : mon onglet,
 * modifiée, sans sélection ; message avec le nombre de cases vidées (0 compris).
 */
function startFrom(
  state: MatchLineupState,
  input: { slots: LineupSlots; emptied: number; sourceLineupId: string | null; sourceLineupName: string | null },
): MatchLineupState {
  return {
    ...state,
    slots: input.slots,
    selectedId: null,
    sourceLineupId: input.sourceLineupId,
    sourceLineupName: input.sourceLineupName,
    dirty: true,
    viewedCoachUid: null,
    // Toujours un message, comme l'app : « Compo chargée. » quand count === 0.
    notice: { kind: "emptied", count: input.emptied },
  };
}

/**
 * Ma proposition reçue en temps réel : mémorise ses slots soumis ; ne
 * restaure ma compo que si elle n'était pas encore connue et que je n'ai
 * rien modifié (jamais d'écrasement d'un brouillon ni d'une compo déjà
 * soumise par cet écran).
 */
function proposalsChanged(
  state: MatchLineupState,
  proposals: MatchLineup[],
  ctx: MatchLineupContext,
): MatchLineupState {
  const mine = proposals.find((proposal) => proposal.coachUid === ctx.myUid) ?? null;
  if (mine === null) return state;
  if (!state.dirty && state.submittedSlots === null) {
    return {
      ...state,
      slots: mine.slots,
      selectedId: null,
      sourceLineupId: mine.sourceLineupId,
      sourceLineupName: mine.sourceLineupName,
      submittedSlots: mine.slots,
    };
  }
  if (state.submittedSlots !== null && lineupSlotsEqual(state.submittedSlots, mine.slots)) return state;
  return { ...state, submittedSlots: mine.slots };
}

/**
 * Reducer pur de l'écran de compo. Retourne `state` inchangé (même
 * référence) quand l'action est sans effet.
 */
export function matchLineupReducer(
  state: MatchLineupState,
  action: MatchLineupAction,
  ctx: MatchLineupContext,
): MatchLineupState {
  switch (action.type) {
    case "showCoach":
      return action.coachUid === ctx.myUid
        ? { ...state, viewedCoachUid: null }
        : { ...state, viewedCoachUid: action.coachUid, selectedId: null };

    case "clear":
      if (isLineupEmpty(state.slots)) return state;
      return {
        ...state,
        slots: { ...EMPTY_LINEUP_SLOTS, formationId: state.slots.formationId },
        selectedId: null,
        sourceLineupId: null,
        sourceLineupName: null,
        dirty: true,
        viewedCoachUid: null,
      };

    case "tapPlayer":
      return tapPlayer(state, action.memberId, ctx);

    case "tapSpot":
      if (state.selectedId === null) return state;
      return place(state, state.selectedId, action.spot, ctx);

    case "benchSelected":
      if (state.selectedId === null || lineupSpotOf(state.slots, state.selectedId) === null) return state;
      return place(state, state.selectedId, { kind: "bench" }, ctx);

    case "drop":
      return drop(state, action.memberId, action.spot, ctx);

    case "swapWithStarter": {
      const spot = lineupSpotOf(state.slots, action.starterId);
      if (spot === null) return state;
      return drop(state, action.benchMemberId, spot, ctx);
    }

    case "adoptProposal": {
      const { proposal } = action;
      const loaded = loadSavedLineup(
        { id: proposal.coachUid, name: "", nameKey: "", slots: proposal.slots, updatedAt: null },
        ctx.event,
      );
      return startFrom(state, {
        ...loaded,
        sourceLineupId: proposal.sourceLineupId,
        sourceLineupName: proposal.sourceLineupName,
      });
    }

    case "loadSaved": {
      const loaded = loadSavedLineup(action.lineup, ctx.event);
      return startFrom(state, {
        ...loaded,
        sourceLineupId: action.lineup.id,
        sourceLineupName: action.lineup.name,
      });
    }

    case "setFormation": {
      if (state.slots.formationId === action.formation.id) return state;
      const applied = applyLineupFormation(state.slots, {
        formationId: action.formation.id,
        slotCount: formationSlotCount(action.formation),
      });
      return {
        ...state,
        slots: applied.slots,
        selectedId: null,
        dirty: true,
        notice: applied.benched > 0 ? { kind: "benched", count: applied.benched } : null,
      };
    }

    case "proposalsChanged":
      return proposalsChanged(state, action.proposals, ctx);

    case "submitStarted":
      if (state.submitting) return state;
      return { ...state, submitting: true };

    case "submitSucceeded":
      return {
        ...state,
        submitting: false,
        submittedSlots: action.slots,
        // Une modification faite pendant l'écriture reste à soumettre.
        dirty: !lineupSlotsEqual(state.slots, action.slots),
      };

    case "submitFailed":
      return { ...state, submitting: false };

    case "dismissNotice":
      if (state.notice === null) return state;
      return { ...state, notice: null };
  }
}

/** Onglet d'un coach de l'équipe au-dessus du terrain. */
export type MatchLineupCoachTab = {
  /** Uid du coach (id de sa proposition). */
  coachUid: string;
  /** « Toi » ou le prénom du coach. */
  label: string;
  /** `true` pour l'onglet du coach connecté. */
  isMe: boolean;
  /** Proposition soumise, `null` si pas encore soumise. */
  proposal: MatchLineup | null;
};

/**
 * Onglet affiché et compo montrée : la mienne (brouillon) ou la proposition
 * d'un collègue (`null` s'il n'a pas encore soumis).
 */
export function matchLineupViewedSlots(
  state: Pick<MatchLineupState, "viewedCoachUid" | "slots">,
  tabs: readonly MatchLineupCoachTab[],
): { viewedTab: MatchLineupCoachTab | null; shownSlots: LineupSlots | null } {
  if (state.viewedCoachUid === null) return { viewedTab: null, shownSlots: state.slots };
  const viewedTab = tabs.find((tab) => tab.coachUid === state.viewedCoachUid) ?? null;
  return { viewedTab, shownSlots: viewedTab?.proposal?.slots ?? null };
}

/**
 * Onglets des coachs : moi d'abord (« Toi », même hors des coachs de
 * l'équipe), puis les collègues triés par prénom. `coaches` ne contient que
 * des coachs ayant un compte (filtrés en amont) ; un ancien coach qui a
 * soumis n'a pas d'onglet. Liste vide s'il n'y a qu'un seul coach.
 */
export function buildMatchLineupCoachTabs(input: {
  coaches: { uid: string; firstName: string }[];
  myUid: string;
  proposals: MatchLineup[];
}): MatchLineupCoachTab[] {
  const byCoach = new Map(input.proposals.map((proposal) => [proposal.coachUid, proposal]));
  const seen = new Set<string>([input.myUid]);
  const others: MatchLineupCoachTab[] = [];
  for (const coach of input.coaches) {
    if (seen.has(coach.uid)) continue;
    seen.add(coach.uid);
    others.push({
      coachUid: coach.uid,
      label: coach.firstName.trim(),
      isMe: false,
      proposal: byCoach.get(coach.uid) ?? null,
    });
  }
  if (others.length === 0) return [];
  others.sort((a, b) => a.label.toLowerCase().localeCompare(b.label.toLowerCase(), "fr"));
  return [
    {
      coachUid: input.myUid,
      label: lineupCopy.myTabLabel,
      isMe: true,
      proposal: byCoach.get(input.myUid) ?? null,
    },
    ...others,
  ];
}

/**
 * Présentation d'une tuile de compo enregistrée. Les pastilles de joueurs
 * sont dessinées par le composant à partir de `lineup.slots`.
 */
export type SavedLineupTileData = {
  lineup: SavedLineup;
  /** Titulaires « non dispo » (absent, non convoqué) / « non confirmés » face au match. */
  warnings: { unavailable: number; unconfirmed: number };
  /** Formation résolue (hors volley), pour le mini-terrain à postes ; `null` au volley ou sans sport. */
  formation: LineupFormation | null;
};

/** Alertes et formation d'une compo enregistrée face au match courant. */
export function buildSavedLineupTileData(
  lineup: SavedLineup,
  event: LineupEvent,
  sport: LineupSport | null,
): SavedLineupTileData {
  return {
    lineup,
    warnings: lineupWarnings(lineup.slots, event),
    formation: sport === null ? null : resolveLineupFormation(sport, lineup.slots.formationId),
  };
}
