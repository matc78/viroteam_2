"use client";

import { useCallback, useEffect, useMemo, useReducer, useState } from "react";
import { useToast } from "@/components/ToastProvider";
import { lineupCopy } from "@/lib/copy/lineupCopy";
import { loadTeamsForClub, watchClubEvent, type ClubEventView } from "@/lib/firebase/eventService";
import {
  deleteSavedLineup,
  saveNamedLineup,
  submitMatchLineupProposal,
  watchMatchLineupProposals,
  watchSavedLineups,
} from "@/lib/firebase/lineupService";
import { listClubMemberRecords } from "@/lib/firebase/memberService";
import { isValidLineupName } from "./lineupDialogs";
import { lineupSportFor, type LineupSport } from "./lineupFormations";
import type { LineupEvent } from "./lineupLogic";
import type { LineupBoardPlayer, MatchLineup, SavedLineup } from "./lineupTypes";
import {
  buildMatchLineupCoachTabs,
  buildSavedLineupTileData,
  initialMatchLineupState,
  matchLineupReducer,
  type MatchLineupAction,
  type MatchLineupCoachTab,
  type MatchLineupState,
  type SavedLineupTileData,
} from "./matchLineupState";
import {
  lineupBoardPlayers,
  lineupCurrentSlotCount,
  lineupHasChanges,
  lineupTeamCoaches,
  matchLineupPhase,
  type LineupMemberSource,
  type MatchLineupTarget,
} from "./matchLineupPage";

/** Paramètres du hook : club actif, compte connecté et match visé. */
export type UseMatchLineupInput = {
  clubId: string | null;
  clubSport: string | null | undefined;
  /** Uid du compte connecté (= id de sa fiche et de sa proposition). */
  uid: string | null;
  /** Équipes que j'entraîne dans le club actif. */
  coachTeamIds: ReadonlySet<string>;
  /** Accès du club actif en chargement : `coachTeamIds` n'est pas encore fiable. */
  accessLoading: boolean;
  /** Match et équipe du lien, `null` si le lien est incomplet. */
  target: MatchLineupTarget | null;
};

/** Bibliothèque de compos de l'équipe, face au match. */
export type MatchLineupLibrary = {
  lineups: SavedLineup[];
  tiles: SavedLineupTileData[];
  loading: boolean;
  failed: boolean;
};

/** Écran prêt : match, plateau, état et actions. */
export type MatchLineupReady = {
  status: "ready";
  event: ClubEventView;
  teamName: string;
  sport: LineupSport;
  players: Record<string, LineupBoardPlayer>;
  tabs: MatchLineupCoachTab[];
  state: MatchLineupState;
  dispatch: (action: MatchLineupAction) => void;
  library: MatchLineupLibrary;
  /** Écrit ma proposition (toast de succès ou d'échec) ; `true` si elle est enregistrée. */
  submit: () => Promise<boolean>;
  /** Enregistre ma compo sous `name` (1..40 caractères) ; rejette en cas d'échec. */
  saveNamed: (name: string) => Promise<void>;
  /** Supprime une compo de la bibliothèque ; rejette en cas d'échec. */
  deleteSaved: (lineup: SavedLineup) => Promise<void>;
};

/** État de l'écran de compo. */
export type MatchLineupView =
  | { status: "loading" }
  | { status: "error"; retry: () => void }
  | { status: "notFound" }
  | { status: "denied" }
  | MatchLineupReady;

/** Équipe et fiches, lues une fois l'accès accordé. */
type LineupBase = {
  teamName: string;
  coachIds: string[];
  members: LineupMemberSource[];
};

/** Convocation vide, avant le chargement du match. */
const NO_EVENT: LineupEvent = { teamMemberIds: [], excludedMemberIds: [], rsvpByMemberId: {} };

/**
 * Écran de compo d'un match (miroir de `MatchLineupController` et de ses
 * providers) : suit le match en direct (RSVP, convocation) et réévalue
 * l'accès à chaque valeur ; seulement si j'entraîne l'équipe d'un match
 * d'une seule équipe, lit l'équipe et les fiches et s'abonne aux
 * propositions des coachs et à la bibliothèque. L'état est remis à zéro en
 * changeant de match (clé du composant appelant) ou en quittant la page
 * (démontage). Prévient avant de quitter avec une compo modifiée non soumise.
 */
export function useMatchLineup(input: UseMatchLineupInput): MatchLineupView {
  const { clubId, clubSport, uid, coachTeamIds, accessLoading, target } = input;
  const { showToast } = useToast();
  const [attempt, setAttempt] = useState(0);
  // `undefined` : première valeur attendue ; `null` : absent ou annulé.
  const [event, setEvent] = useState<ClubEventView | null | undefined>(undefined);
  const [eventFailed, setEventFailed] = useState(false);
  const [base, setBase] = useState<LineupBase | null>(null);
  const [baseFailed, setBaseFailed] = useState(false);
  const [proposals, setProposals] = useState<MatchLineup[] | null>(null);
  const [proposalsFailed, setProposalsFailed] = useState(false);
  const [saved, setSaved] = useState<{ lineups: SavedLineup[]; loading: boolean; failed: boolean }>({
    lineups: [],
    loading: true,
    failed: false,
  });

  const sport = lineupSportFor(clubSport);
  const eventId = target?.eventId ?? null;
  const teamId = target?.teamId ?? null;
  const phase = matchLineupPhase({
    event: target === null ? null : event,
    eventFailed,
    teamId: teamId ?? "",
    coachTeamIds,
    clubSport,
    baseLoaded: base !== null,
    baseFailed,
    proposalsLoaded: proposals !== null,
    proposalsFailed,
    accessLoading,
  });
  // Accès accordé sur le match à jour (fiches et propositions pas encore forcément lues).
  const allowed = event != null && phase !== "denied" && phase !== "notFound" && !eventFailed;

  // Le reducer lit le match courant et le nombre de cases de la formation de
  // l'état qu'il reçoit (pas celui du dernier rendu).
  const ctxEvent: LineupEvent = event ?? NO_EVENT;
  const [state, dispatch] = useReducer(
    (current: MatchLineupState, action: MatchLineupAction) =>
      matchLineupReducer(current, action, {
        event: ctxEvent,
        myUid: uid ?? "",
        formationSlotCount: sport === null ? null : lineupCurrentSlotCount(sport, current.slots.formationId),
      }),
    null,
    () => initialMatchLineupState(null),
  );

  // 1. Match suivi en direct : chaque valeur réévalue l'accès.
  useEffect(() => {
    if (clubId === null || uid === null || eventId === null) return;
    setEvent(undefined);
    setEventFailed(false);
    return watchClubEvent(
      { clubId, eventId },
      (next) => setEvent(next),
      () => setEventFailed(true),
    );
  }, [clubId, uid, eventId, attempt]);

  // 2. Équipe et fiches (lisibles par tout membre du club) : lues en parallèle
  // du match pour ne pas attendre le verdict d'accès.
  useEffect(() => {
    if (clubId === null || teamId === null) return;
    let cancelled = false;
    setBaseFailed(false);
    void (async () => {
      try {
        const [teams, members] = await Promise.all([loadTeamsForClub(clubId), listClubMemberRecords(clubId)]);
        if (cancelled) return;
        const team = teams.find((option) => option.id === teamId);
        setBase({ teamName: team?.name ?? "", coachIds: team?.coachIds ?? [], members });
      } catch {
        if (!cancelled) setBaseFailed(true);
      }
    })();
    return () => {
      cancelled = true;
    };
  }, [clubId, teamId, attempt]);

  // 3. Abonnements : uniquement tant que l'accès est accordé (aucune lecture sinon).
  useEffect(() => {
    if (!allowed || clubId === null || eventId === null || teamId === null) return;
    setProposals(null);
    setProposalsFailed(false);
    const stopProposals = watchMatchLineupProposals(
      { clubId, eventId, teamId },
      (next) => {
        setProposals(next);
        dispatch({ type: "proposalsChanged", proposals: next });
      },
      () => setProposalsFailed(true),
    );
    setSaved({ lineups: [], loading: true, failed: false });
    const stopSaved = watchSavedLineups(
      { clubId, teamId },
      (lineups) => setSaved({ lineups, loading: false, failed: false }),
      () => setSaved((previous) => ({ ...previous, loading: false, failed: true })),
    );
    return () => {
      stopProposals();
      stopSaved();
    };
  }, [allowed, clubId, eventId, teamId, attempt]);

  // Messages de l'état (cases vidées, renvoyés au banc) : affichés puis effacés.
  useEffect(() => {
    if (state.notice === null) return;
    showToast(lineupCopy.noticeMessage(state.notice), "info");
    dispatch({ type: "dismissNotice" });
  }, [state.notice, showToast]);

  // Compo modifiée non soumise : le navigateur demande confirmation avant de quitter.
  const guardUnload = lineupHasChanges(state.slots, state.submittedSlots) && !state.submitting;
  useEffect(() => {
    if (!guardUnload) return;
    const onBeforeUnload = (event: BeforeUnloadEvent) => {
      event.preventDefault();
      event.returnValue = "";
    };
    window.addEventListener("beforeunload", onBeforeUnload);
    return () => window.removeEventListener("beforeunload", onBeforeUnload);
  }, [guardUnload]);

  const players = useMemo(() => lineupBoardPlayers(base?.members ?? []), [base]);
  const coaches = useMemo(() => lineupTeamCoaches(base?.coachIds ?? [], base?.members ?? []), [base]);
  const tabs = useMemo(
    () => buildMatchLineupCoachTabs({ coaches, myUid: uid ?? "", proposals: proposals ?? [] }),
    [coaches, uid, proposals],
  );
  const tiles = useMemo(
    () =>
      event == null || sport === null
        ? []
        : saved.lineups.map((lineup) => buildSavedLineupTileData(lineup, event, sport)),
    [event, sport, saved.lineups],
  );

  const submit = useCallback(async (): Promise<boolean> => {
    if (state.submitting || uid === null || clubId === null || eventId === null || teamId === null) return false;
    const slots = state.slots;
    dispatch({ type: "submitStarted" });
    try {
      await submitMatchLineupProposal({
        clubId,
        eventId,
        teamId,
        uid,
        slots,
        sourceLineupId: state.sourceLineupId,
        sourceLineupName: state.sourceLineupName,
      });
      dispatch({ type: "submitSucceeded", slots });
      showToast(lineupCopy.submitSuccess, "success");
      return true;
    } catch {
      dispatch({ type: "submitFailed" });
      showToast(lineupCopy.submitFailed, "error");
      return false;
    }
  }, [state, uid, clubId, eventId, teamId, showToast]);

  const saveNamed = useCallback(
    async (name: string) => {
      const trimmed = name.trim();
      if (!isValidLineupName(trimmed) || uid === null || clubId === null || teamId === null) {
        throw new Error("nom de compo invalide ou session absente");
      }
      const result = await saveNamedLineup({ clubId, teamId, uid, name: trimmed, slots: state.slots });
      showToast(result === "created" ? lineupCopy.saveCreated : lineupCopy.saveUpdated, "success");
    },
    [uid, clubId, teamId, state.slots, showToast],
  );

  const deleteSaved = useCallback(
    async (lineup: SavedLineup) => {
      if (clubId === null || teamId === null) return;
      await deleteSavedLineup({ clubId, teamId, lineupId: lineup.id });
    },
    [clubId, teamId],
  );

  const retry = useCallback(() => setAttempt((count) => count + 1), []);

  if (phase === "error") return { status: "error", retry };
  if (phase !== "ready" || event == null || base === null || sport === null) {
    return { status: phase === "ready" ? "loading" : phase };
  }
  return {
    status: "ready",
    event,
    teamName: base.teamName,
    sport,
    players,
    tabs,
    state,
    dispatch,
    library: { lineups: saved.lineups, tiles, loading: saved.loading, failed: saved.failed },
    submit,
    saveNamed,
    deleteSaved,
  };
}
