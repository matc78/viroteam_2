"use client";

import { Suspense, useMemo, useState } from "react";
import { useRouter, useSearchParams } from "next/navigation";
import { useReportPageReady } from "@/components/common/PageLoadProvider";
import { DashboardSkeleton } from "@/components/dashboard/DashboardSkeleton";
import { LineupAdoptDialog } from "@/components/lineup/LineupAdoptDialog";
import { LineupBoard } from "@/components/lineup/LineupBoard";
import { LineupClearDialog } from "@/components/lineup/LineupClearDialog";
import { LineupFormationDialog } from "@/components/lineup/LineupFormationDialog";
import { LineupSaveDialog } from "@/components/lineup/LineupSaveDialog";
import { SavedLineupsDialog } from "@/components/lineup/SavedLineupsDialog";
import { BackIconButton } from "@/components/ui/BackIconButton";
import { Button } from "@/components/ui/Button";
import { EmptyState } from "@/components/ui/EmptyState";
import { PageHeader } from "@/components/ui/PageHeader";
import { StatusBadge } from "@/components/ui/StatusBadge";
import { useBureauCapabilities } from "@/lib/auth/useBureauCapabilities";
import { lineupCopy } from "@/lib/copy/lineupCopy";
import { useAuth } from "@/lib/firebase/AuthProvider";
import { formatEventWhen } from "@/lib/firebase/eventService";
import { lineupBrowserStorage, skipClearConfirm } from "@/lib/lineup/lineupDialogs";
import { formationLabel, lineupFormationsFor, resolveLineupFormation } from "@/lib/lineup/lineupFormations";
import {
  formatLineupSubmittedAt,
  lineupFilledBadge,
  parseMatchLineupTarget,
  type MatchLineupTarget,
} from "@/lib/lineup/matchLineupPage";
import { useMatchLineup, type MatchLineupReady, type UseMatchLineupInput } from "@/lib/lineup/useMatchLineup";
import { LineupActionBar } from "./LineupActionBar";
import styles from "./page.module.css";

const PLANNING_HREF = "/planning";
const LINEUP_ROUTE = "/lineup";

type LineupDialog = "formation" | "saved" | "save" | "clear" | "adopt" | null;

/** Écran prêt : en-tête, outils, plateau, bouton principal et dialogs. */
function MatchLineupReadyView({ view, onBack }: { view: MatchLineupReady; onBack: () => void }) {
  const { event, teamName, sport, players, tabs, state, dispatch, library } = view;
  const [dialog, setDialog] = useState<LineupDialog>(null);

  const isMine = state.viewedCoachUid === null;
  const viewedTab = isMine ? null : (tabs.find((tab) => tab.coachUid === state.viewedCoachUid) ?? null);
  const colleagueProposal = viewedTab?.proposal ?? null;
  const shownSlots = isMine ? state.slots : (colleagueProposal?.slots ?? null);
  const formation = resolveLineupFormation(sport, shownSlots?.formationId ?? state.slots.formationId);
  const myFormation = resolveLineupFormation(sport, state.slots.formationId);
  const formations = lineupFormationsFor(sport);
  const filled = shownSlots === null ? null : lineupFilledBadge(shownSlots, formation);
  const mySubmitted = state.submittedSlots !== null;

  let subline: string | null = null;
  if (isMine && state.sourceLineupName !== null) subline = lineupCopy.basedOn(state.sourceLineupName);
  if (!isMine && colleagueProposal?.submittedAt) {
    subline = lineupCopy.submittedOn(formatLineupSubmittedAt(colleagueProposal.submittedAt));
  }

  function requestClear() {
    if (skipClearConfirm(lineupBrowserStorage())) dispatch({ type: "clear" });
    else setDialog("clear");
  }

  function adopt() {
    if (colleagueProposal === null) return;
    if (state.dirty) setDialog("adopt");
    else dispatch({ type: "adoptProposal", proposal: colleagueProposal });
  }

  return (
    <div className={styles.page}>
      <div className={styles.headerRow}>
        <BackIconButton label={lineupCopy.backToPlanning} onClick={onBack} className={styles.backButton} />
        <PageHeader
          eyebrow={teamName === "" ? lineupCopy.title : `${lineupCopy.title} · ${teamName}`}
          title={event.title}
          description={
            <span className={styles.meta}>
              {filled === null ? null : (
                <StatusBadge tone={filled.complete ? "success" : "neutral"}>{filled.label}</StatusBadge>
              )}
              <span>{formatEventWhen(event.startsAt)}</span>
              {subline === null ? null : <span className={styles.subline}>{subline}</span>}
            </span>
          }
          actions={
            isMine ? (
              <LineupActionBar
                formationLabel={myFormation !== null && formations.length > 1 ? formationLabel(myFormation) : null}
                savedCount={library.lineups.length}
                empty={Object.keys(state.slots.zones).length === 0 && state.slots.liberoId === null}
                onFormation={() => setDialog("formation")}
                onSavedLineups={() => setDialog("saved")}
                onSave={() => setDialog("save")}
                onClear={requestClear}
              />
            ) : null
          }
        />
      </div>

      <LineupBoard
        sport={sport}
        event={event}
        players={players}
        state={state}
        dispatch={dispatch}
        tabs={tabs}
        onFormationClick={formations.length > 1 ? () => setDialog("formation") : undefined}
      />

      {isMine ? (
        <div className={styles.footer}>
          <Button
            variant="primary"
            disabled={state.submitting || (mySubmitted && !state.dirty)}
            aria-busy={state.submitting}
            onClick={() => void view.submit()}
          >
            {mySubmitted ? lineupCopy.resubmitAction : lineupCopy.submitAction}
          </Button>
        </div>
      ) : colleagueProposal !== null ? (
        <div className={styles.footer}>
          <Button variant="primary" onClick={adopt}>
            {lineupCopy.adoptAction}
          </Button>
        </div>
      ) : null}

      {dialog === "formation" && myFormation !== null ? (
        <LineupFormationDialog
          formations={formations}
          selectedId={myFormation.id}
          onSelect={(picked) => dispatch({ type: "setFormation", formation: picked })}
          onClose={() => setDialog(null)}
        />
      ) : null}
      {dialog === "saved" ? (
        <SavedLineupsDialog
          sport={sport}
          event={event}
          players={players}
          tiles={library.tiles}
          loading={library.loading}
          loadFailed={library.failed}
          onLoad={(lineup) => dispatch({ type: "loadSaved", lineup })}
          onDelete={view.deleteSaved}
          onClose={() => setDialog(null)}
        />
      ) : null}
      {dialog === "save" ? (
        <LineupSaveDialog
          initialName={state.sourceLineupName ?? ""}
          existingLineups={library.lineups}
          onSave={view.saveNamed}
          onClose={() => setDialog(null)}
        />
      ) : null}
      {dialog === "clear" ? (
        <LineupClearDialog onConfirm={() => dispatch({ type: "clear" })} onClose={() => setDialog(null)} />
      ) : null}
      {dialog === "adopt" && colleagueProposal !== null ? (
        <LineupAdoptDialog
          onConfirm={() => dispatch({ type: "adoptProposal", proposal: colleagueProposal })}
          onClose={() => setDialog(null)}
        />
      ) : null}
    </div>
  );
}

/** Écran d'un match : chargement, erreur, accès refusé ou compo prête. */
function MatchLineupScreen(props: UseMatchLineupInput & { onBack: () => void }) {
  const view = useMatchLineup(props);
  // Changement de club sur cette page : lève le voile de chargement.
  useReportPageReady(view.status !== "loading", LINEUP_ROUTE);
  if (view.status === "ready") return <MatchLineupReadyView view={view} onBack={props.onBack} />;
  if (view.status === "loading") return <DashboardSkeleton variant="members" />;

  const back = <BackIconButton label={lineupCopy.backToPlanning} onClick={props.onBack} className={styles.backButton} />;
  return (
    <div className={styles.page}>
      <div className={styles.headerRow}>
        {back}
        <PageHeader title={lineupCopy.title} />
      </div>
      {view.status === "denied" ? (
        <EmptyState title={lineupCopy.accessDeniedTitle} variant="block">
          {lineupCopy.accessDeniedHint}
        </EmptyState>
      ) : (
        <EmptyState
          variant="block"
          action={
            view.status === "error" ? <Button onClick={view.retry}>{lineupCopy.retryAction}</Button> : undefined
          }
        >
          {lineupCopy.loadError}
        </EmptyState>
      )}
    </div>
  );
}

/**
 * Page « Compo » d'un match (`/lineup?event=…&team=…`). Panneau keep-alive :
 * le lien n'est lu que tant que la page est affichée (les autres modules
 * ont leurs propres paramètres) ; changer de match remonte l'écran à neuf.
 */
function LineupPageContent({ isPanelActive }: { isPanelActive: boolean }) {
  const router = useRouter();
  const searchParams = useSearchParams();
  const { activeClub, user } = useAuth();
  const caps = useBureauCapabilities();
  const coachTeamIds = useMemo(() => new Set(caps.access.coachTeamIds), [caps.access.coachTeamIds]);

  const liveTarget = isPanelActive ? parseMatchLineupTarget(searchParams) : null;
  const [target, setTarget] = useState<MatchLineupTarget | null>(liveTarget);
  if (isPanelActive && (liveTarget?.eventId !== target?.eventId || liveTarget?.teamId !== target?.teamId)) {
    setTarget(liveTarget);
  }

  const clubId = activeClub?.id ?? null;
  return (
    <MatchLineupScreen
      key={`${clubId ?? ""}:${target?.eventId ?? ""}:${target?.teamId ?? ""}`}
      clubId={clubId}
      clubSport={activeClub?.sport}
      uid={user?.uid ?? null}
      coachTeamIds={coachTeamIds}
      target={target}
      onBack={() => router.push(PLANNING_HREF)}
    />
  );
}

/** Client Compo (Suspense pour searchParams). */
export function LineupPageClient({ isPanelActive = true }: { isPanelActive?: boolean }) {
  return (
    <Suspense fallback={<DashboardSkeleton variant="members" />}>
      <LineupPageContent isPanelActive={isPanelActive} />
    </Suspense>
  );
}
