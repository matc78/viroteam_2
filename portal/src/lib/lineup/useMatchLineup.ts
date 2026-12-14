"use client";

import { useCallback, useEffect, useMemo, useReducer, useState } from "react";
import { useToast } from "@/components/ToastProvider";
import type { LineupBoardPlayer } from "@/components/lineup/LineupBoard";
import { lineupCopy } from "@/lib/copy/lineupCopy";
import { getClubEvent, loadTeamsForClub, type ClubEventView } from "@/lib/firebase/eventService";
import {
  deleteSavedLineup,
  saveNamedLineup,
  submitMatchLineupProposal,
  watchMatchLineupProposals,
  watchSavedLineups,
} from "@/lib/firebase/lineupService";
import { listClubMembers } from "@/lib/firebase/memberService";
import { isValidLineupName } from "./lineupDialogs";
import { lineupSportFor, type LineupSport } from "./lineupFormations";
import type { LineupEvent } from "./lineupLogic";
import type { MatchLineup, SavedLineup } from "./lineupTypes";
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
  lineupTeamCoaches,
  matchLineupAccess,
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
  /** Écrit ma proposition (toast de succès ou d'échec). */
  submit: () => Promise<void>;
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

/** Données lues une fois l'accès accordé. */
type LineupBase = {
  event: ClubEventView;
  teamName: string;
  coachIds: string[];
  members: LineupMemberSource[];
};

type LoadPhase =
  | { status: "loading" }
  | { status: "error" }
  | { status: "notFound" }
  | { status: "denied" }
  | { status: "allowed"; base: LineupBase };

/** Convocation vide, avant le chargement du match. */
const NO_EVENT: LineupEvent = { teamMemberIds: [], excludedMemberIds: [], rsvpByMemberId: {} };

/**
 * Écran de compo d'un match (miroir de `MatchLineupController` et de ses
 * providers) : lit le match et l'équipe, contrôle l'accès, puis — seulement
 * si j'entraîne l'équipe d'un match d'une seule équipe — lit les fiches et
 * s'abonne aux propositions des coachs et à la bibliothèque. L'état est
 * remis à zéro en changeant de match (clé du composant appelant). Prévient
 * avant de quitter la page avec une compo modifiée non soumise.
 */
export function useMatchLineup(input: UseMatchLineupInput): MatchLineupView {
  const { clubId, clubSport, uid, coachTeamIds, target } = input;
  const { showToast } = useToast();
  const [phase, setPhase] = useState<LoadPhase>({ status: "loading" });
  const [attempt, setAttempt] = useState(0);
  const [proposals, setProposals] = useState<MatchLineup[] | null>(null);
  const [proposalsFailed, setProposalsFailed] = useState(false);
  const [saved, setSaved] = useState<{ lineups: SavedLineup[]; loading: boolean; failed: boolean }>({
    lineups: [],
    loading: true,
    failed: false,
  });

  const sport = lineupSportFor(clubSport);
  const base = phase.status === "allowed" ? phase.base : null;
  const coachKey = [...coachTeamIds].sort().join(",");
  const eventId = target?.eventId ?? null;
  const teamId = target?.teamId ?? null;

  // Le reducer lit le match courant et le nombre de cases de la formation de
  // l'état qu'il reçoit (pas celui du dernier rendu).
  const ctxEvent: LineupEvent = base?.event ?? NO_EVENT;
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

  // 1. Match, équipe et contrôle d'accès ; les fiches seulement si autorisé.
  useEffect(() => {
    if (clubId === null || uid === null) return;
    if (eventId === null || teamId === null) {
      setPhase({ status: "notFound" });
      return;
    }
    let cancelled = false;
    setPhase({ status: "loading" });
    void (async () => {
      try {
        const [teams, event] = await Promise.all([loadTeamsForClub(clubId), getClubEvent(clubId, eventId)]);
        const access = matchLineupAccess({
          event,
          teamId,
          coachTeamIds: new Set(coachKey === "" ? [] : coachKey.split(",")),
          clubSport,
        });
        if (access !== "allowed" || event === null) {
          if (!cancelled) setPhase({ status: access === "allowed" ? "notFound" : access });
          return;
        }
        const members = await listClubMembers(clubId);
        if (cancelled) return;
        const team = teams.find((option) => option.id === teamId);
        setPhase({
          status: "allowed",
          base: { event, teamName: team?.name ?? "", coachIds: team?.coachIds ?? [], members },
        });
      } catch {
        if (!cancelled) setPhase({ status: "error" });
      }
    })();
    return () => {
      cancelled = true;
    };
  }, [clubId, uid, eventId, teamId, coachKey, clubSport, attempt]);

  const allowed = base !== null;

  // 2. Abonnements : uniquement après un accès accordé (aucune lecture sinon).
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
  }, [allowed, clubId, eventId, teamId]);

  // Messages de l'état (cases vidées, renvoyés au banc) : affichés puis effacés.
  useEffect(() => {
    if (state.notice === null) return;
    showToast(lineupCopy.noticeMessage(state.notice), "info");
    dispatch({ type: "dismissNotice" });
  }, [state.notice, showToast]);

  // Compo modifiée non soumise : le navigateur demande confirmation avant de quitter.
  const guardUnload = state.dirty && !state.submitting;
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
      base === null || sport === null
        ? []
        : saved.lineups.map((lineup) => buildSavedLineupTileData(lineup, base.event, sport)),
    [base, sport, saved.lineups],
  );

  const submit = useCallback(async () => {
    if (state.submitting || uid === null || clubId === null || eventId === null || teamId === null) return;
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
    } catch {
      dispatch({ type: "submitFailed" });
      showToast(lineupCopy.submitFailed, "error");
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

  if (phase.status === "error" || proposalsFailed) return { status: "error", retry };
  if (phase.status !== "allowed") return phase;
  // Attendre la première valeur des propositions (évite la course placement / restauration).
  if (proposals === null || sport === null) return { status: "loading" };
  return {
    status: "ready",
    event: phase.base.event,
    teamName: phase.base.teamName,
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
