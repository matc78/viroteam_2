"use client";

import { Suspense, useMemo, useState } from "react";
import { useRouter, useSearchParams } from "next/navigation";
import { useOptionalPageLoad, useReportPageReady } from "@/components/common/PageLoadProvider";
import { DashboardSkeleton } from "@/components/dashboard/DashboardSkeleton";
import { LineupAdoptDialog } from "@/components/lineup/LineupAdoptDialog";
import { LineupBoard } from "@/components/lineup/LineupBoard";
import { LineupClearDialog } from "@/components/lineup/LineupClearDialog";
import { LineupFormationDialog } from "@/components/lineup/LineupFormationDialog";
import { LineupLeaveDialog } from "@/components/lineup/LineupLeaveDialog";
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
  lineupHasChanges,
  parseMatchLineupTarget,
} from "@/lib/lineup/matchLineupPage";
import { matchLineupViewedSlots } from "@/lib/lineup/matchLineupState";
import { useMatchLineup, type MatchLineupReady, type UseMatchLineupInput } from "@/lib/lineup/useMatchLineup";
import { LineupActionBar } from "./LineupActionBar";
import { useLineupLeaveGuard } from "./useLineupLeaveGuard";
import styles from "./page.module.css";

const PLANNING_HREF = "/planning";
const LINEUP_ROUTE = "/lineup";

type LineupDialog = "formation" | "saved" | "save" | "clear" | "adopt" | null;

/** Écran prêt : en-tête, outils, plateau, bouton principal et dialogs. */
function MatchLineupReadyView({ view }: { view: MatchLineupReady }) {
  const { event, teamName, sport, players, tabs, state, dispatch, library } = view;
  const [dialog, setDialog] = useState<LineupDialog>(null);
  const router = useRouter();
  const pageLoad = useOptionalPageLoad();
  // Destination demandée alors que ma compo a des changements non soumis.
  const [leaveHref, setLeaveHref] = useState<string | null>(null);
  const hasChanges = lineupHasChanges(state.slots, state.submittedSlots);

  function leaveTo(href: string) {
    setLeaveHref(null);
    pageLoad?.beginPageLoad(href);
    router.push(href);
  }

  function requestLeave(href: string) {
    if (hasChanges) setLeaveHref(href);
    else leaveTo(href);
  }

  async function submitAndLeave() {
    if (leaveHref === null) return;
    const target = leaveHref;
    if (await view.submit()) leaveTo(target);
  }

  useLineupLeaveGuard(hasChanges && leaveHref === null, setLeaveHref);

  const isMine = state.viewedCoachUid === null;
  const { viewedTab, shownSlots } = matchLineupViewedSlots(state, tabs);
  const colleagueProposal = viewedTab?.proposal ?? null;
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
        <BackIconButton
          label={lineupCopy.backToPlanning}
          onClick={() => requestLeave(PLANNING_HREF)}
          className={styles.backButton}
        />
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
                onFormation={() => setDialog("formation")}
                onSavedLineups={() => setDialog("saved")}
                onSave={() => setDialog("save")}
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
        onClear={requestClear}
        primaryAction={
          isMine ? (
            <Button
              variant="primary"
              className={styles.submitButton}
              disabled={state.submitting || !hasChanges}
              aria-busy={state.submitting}
              onClick={() => void view.submit()}
            >
              {mySubmitted ? lineupCopy.resubmitAction : lineupCopy.submitAction}
            </Button>
          ) : colleagueProposal !== null ? (
            <Button variant="primary" onClick={adopt}>
              {lineupCopy.adoptAction}
            </Button>
          ) : null
        }
      />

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
      {leaveHref !== null ? (
        <LineupLeaveDialog
          submitting={state.submitting}
          onSubmitAndLeave={() => void submitAndLeave()}
          onDiscardAndLeave={() => leaveTo(leaveHref)}
          onClose={() => setLeaveHref(null)}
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
  if (view.status === "ready") return <MatchLineupReadyView view={view} />;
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
 * Page « Compo » d'un match (`/lineup?event=…&team=…`) : changer de match
 * remonte l'écran à neuf.
 */
function LineupPageContent() {
  const router = useRouter();
  const searchParams = useSearchParams();
  const { activeClub, user, activeClubAccessLoading } = useAuth();
  const caps = useBureauCapabilities();
  const coachTeamIds = useMemo(() => new Set(caps.access.coachTeamIds), [caps.access.coachTeamIds]);

  const target = parseMatchLineupTarget(searchParams);

  const clubId = activeClub?.id ?? null;
  return (
    <MatchLineupScreen
      key={`${clubId ?? ""}:${target?.eventId ?? ""}:${target?.teamId ?? ""}`}
      clubId={clubId}
      clubSport={activeClub?.sport}
      uid={user?.uid ?? null}
      coachTeamIds={coachTeamIds}
      accessLoading={activeClubAccessLoading}
      target={target}
      onBack={() => router.push(PLANNING_HREF)}
    />
  );
}

/**
 * Client Compo (Suspense pour searchParams). Contrairement aux autres
 * modules keep-alive, rien n'est monté hors de la page : quitter `/lineup`
 * démonte l'écran (brouillon perdu comme dans l'app, abonnements et
 * `beforeunload` levés) et y revenir repart à neuf.
 */
export function LineupPageClient({ isPanelActive = true }: { isPanelActive?: boolean }) {
  if (!isPanelActive) return null;
  return (
    <Suspense fallback={<DashboardSkeleton variant="members" />}>
      <LineupPageContent />
    </Suspense>
  );
}
