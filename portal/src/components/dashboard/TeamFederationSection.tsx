"use client";

import { useCallback, useEffect, useState } from "react";
import { createPortal } from "react-dom";
import { Button } from "@/components/ui/Button";
import { StatusBadge } from "@/components/ui/StatusBadge";
import { federationCopy as copy } from "@/lib/copy/federationCopy";
import {
  callableErrorMessage,
  refreshTeamFederation,
  unlinkTeamFederation,
} from "@/lib/firebase/callableService";
import type { TeamOption } from "@/lib/firebase/eventService";
import type { ClubMemberRecord } from "@/lib/firebase/memberService";
import {
  loadPoolData,
  loadTeamFederationLink,
} from "@/lib/firebase/standingsService";
import { poolHasNoUpcomingMatch } from "@/lib/standings/poolTeamSeason";
import {
  FEDERATION_PROVIDERS,
  federationProviderFromId,
  type FederationProviderId,
  type TeamFederationLink,
} from "@/lib/standings/standingsTypes";
import { TeamFederationLinkDialog } from "./TeamFederationLinkDialog";
import styles from "./TeamDetailPanel.module.css";
import { useLoadingActivity } from "@/lib/ui/loadingActivity";

/** Props de la section fédérale du panneau équipe. */
type TeamFederationSectionProps = {
  clubId: string;
  /** Fédération du sport du club : repli tant que l’équipe n’est pas liée. */
  provider: FederationProviderId;
  team: TeamOption;
  /** Noms / avatars des joueurs (étape convocations de la liaison). */
  membersById: ReadonlyMap<string, ClubMemberRecord>;
  /** Lier / modifier / actualiser / délier (droit équipes ou coach de l’équipe). */
  canManage: boolean;
};

type LinkState =
  | { status: "loading" }
  | { status: "error" }
  | { status: "ready"; link: TeamFederationLink | null };

/** Message d’une erreur de callable (texte du serveur), sinon générique. */
function errorMessage(error: unknown): string {
  return callableErrorMessage(error, copy.actionFailed);
}

/**
 * Lien fédéral d’une équipe (club de volley ou de hand) : poule liée, dernière synchro,
 * Lier / Modifier (dialog en deux étapes), Actualiser et Délier avec
 * confirmation sur place.
 */
export function TeamFederationSection({
  clubId,
  provider: clubProvider,
  team,
  membersById,
  canManage,
}: TeamFederationSectionProps) {
  const teamId = team.id;
  const [state, setState] = useState<LinkState>({ status: "loading" });
  const [busy, setBusy] = useState(false);
  const [linking, setLinking] = useState(false);
  /** Dialog ouvert sur un champ vide (changement de poule en cours de saison). */
  const [startEmpty, setStartEmpty] = useState(false);
  const [phaseEnded, setPhaseEnded] = useState(false);
  const [confirming, setConfirming] = useState(false);
  const [deleteMatches, setDeleteMatches] = useState(false);
  const [notice, setNotice] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  useLoadingActivity(state.status === "loading");

  const reload = useCallback(async () => {
    try {
      const link = await loadTeamFederationLink(clubId, teamId);
      setState({ status: "ready", link });
      setPhaseEnded(false);
      if (link) {
        try {
          const pool = await loadPoolData(clubId, teamId);
          setPhaseEnded(
            poolHasNoUpcomingMatch(pool.matches, link.teamKey, new Date()),
          );
        } catch {
          // Le rappel est facultatif : sans les matchs, on ne le montre pas.
        }
      }
    } catch {
      setState({ status: "error" });
    }
  }, [clubId, teamId]);

  useEffect(() => {
    setState({ status: "loading" });
    setLinking(false);
    setStartEmpty(false);
    setPhaseEnded(false);
    setConfirming(false);
    setDeleteMatches(false);
    setNotice(null);
    setError(null);
    void reload();
  }, [reload]);

  function openLinkDialog(empty = false) {
    setNotice(null);
    setError(null);
    setStartEmpty(empty);
    setLinking(true);
  }

  async function handleRefresh() {
    setBusy(true);
    setNotice(null);
    setError(null);
    try {
      const report = await refreshTeamFederation({ clubId, teamId });
      setNotice(copy.refreshed(report.created + report.updated));
      await reload();
    } catch (caught) {
      setError(errorMessage(caught));
    } finally {
      setBusy(false);
    }
  }

  async function handleUnlink() {
    setBusy(true);
    setNotice(null);
    setError(null);
    try {
      const result = await unlinkTeamFederation({
        clubId,
        teamId,
        deleteImportedMatches: deleteMatches,
      });
      setConfirming(false);
      setDeleteMatches(false);
      setNotice(
        deleteMatches
          ? copy.unlinkedWithMatches(provider, result.deletedMatches)
          : copy.unlinked(provider),
      );
      await reload();
    } catch (caught) {
      setError(errorMessage(caught));
    } finally {
      setBusy(false);
    }
  }

  const link = state.status === "ready" ? state.link : null;
  // Fournisseur du lien d’abord (comme l’app), puis celui du sport du club.
  const provider = federationProviderFromId(link?.provider) ?? clubProvider;
  const showVenuesNotice = !FEDERATION_PROVIDERS[provider].providesVenues;

  return (
    <section className={styles.section} aria-labelledby="team-federation">
      <div className={styles.sectionHeader}>
        <h3 id="team-federation" className={styles.sectionTitle}>
          {copy.sectionTitle(provider)}
        </h3>
        {link && canManage && !confirming ? (
          <div className={styles.federationActions}>
            <Button
              size="sm"
              variant="ghost"
              disabled={busy}
              onClick={() => openLinkDialog()}
            >
              {copy.editLink}
            </Button>
            <Button
              size="sm"
              variant="ghost"
              disabled={busy}
              aria-busy={busy}
              onClick={() => void handleRefresh()}
            >
              {busy ? copy.refreshing(provider) : copy.refresh}
            </Button>
            <Button
              size="sm"
              variant="ghost"
              className={styles.dangerTrigger}
              disabled={busy}
              onClick={() => {
                setNotice(null);
                setError(null);
                setConfirming(true);
              }}
            >
              {copy.unlink}
            </Button>
          </div>
        ) : null}
      </div>

      {state.status === "loading" ? (
        <p className={styles.emptyText} aria-live="polite">
          {copy.loading(provider)}
        </p>
      ) : state.status === "error" ? (
        <p className={styles.error} role="alert">
          {copy.loadFailed(provider)}
        </p>
      ) : !link ? (
        <>
          <p className={styles.emptyText}>
            {copy.notLinked(provider)}
            {canManage ? ` ${copy.linkActionHint}` : ""}
          </p>
          {canManage ? (
            <div>
              <Button
                size="sm"
                variant="secondary"
                onClick={() => openLinkDialog()}
              >
                {copy.linkAction(provider)}
              </Button>
            </div>
          ) : null}
        </>
      ) : (
        <div className={styles.federationBody}>
          {link.poolLabel ? (
            <p className={styles.federationPool}>{link.poolLabel}</p>
          ) : null}
          <p className={styles.emptyText}>{copy.teamInPool(link.teamName)}</p>
          {link.lastSyncFailed ? (
            <p className={styles.empty}>
              <StatusBadge tone="warning" dot>
                {copy.syncFailed}
              </StatusBadge>
            </p>
          ) : link.lastSyncAt ? (
            <p className={styles.emptyText}>{copy.lastSync(link.lastSyncAt)}</p>
          ) : null}
          {phaseEnded && canManage && !confirming ? (
            <div className={styles.federationPhase}>
              <StatusBadge
                tone="info"
                onClick={() => openLinkDialog(true)}
                actionLabel={copy.newPhaseAction}
              >
                {copy.newPhaseBadge}
              </StatusBadge>
              <p className={styles.federationHint}>{copy.newPhaseHint}</p>
            </div>
          ) : null}
          {link.url ? (
            <a
              className={styles.federationLink}
              href={link.url}
              target="_blank"
              rel="noopener noreferrer"
            >
              {copy.openOnSite(provider)}
            </a>
          ) : null}
          {showVenuesNotice ? (
            <p className={styles.federationHint}>
              {copy.venuesNotProvided(provider)}
            </p>
          ) : null}
        </div>
      )}

      {confirming ? (
        <div className={styles.federationConfirm}>
          <p className={styles.dangerText}>
            <strong>{copy.unlinkTitle(provider)}</strong> {copy.unlinkBody}
          </p>
          <label className={styles.federationCheck}>
            <input
              type="checkbox"
              checked={deleteMatches}
              disabled={busy}
              onChange={(event) => setDeleteMatches(event.target.checked)}
            />
            <span>
              {copy.deleteImportedMatches}
              <span className={styles.federationHint}>
                {copy.deleteImportedMatchesHint}
              </span>
            </span>
          </label>
          <div className={styles.dangerActions}>
            <Button
              size="sm"
              variant="danger"
              disabled={busy}
              aria-busy={busy}
              onClick={() => void handleUnlink()}
            >
              {copy.confirmUnlink}
            </Button>
            <Button
              size="sm"
              variant="ghost"
              disabled={busy}
              onClick={() => setConfirming(false)}
            >
              {copy.cancel}
            </Button>
          </div>
        </div>
      ) : null}

      {notice ? (
        <p className={styles.federationNotice} aria-live="polite">
          {notice}
        </p>
      ) : null}
      {error ? (
        <p className={styles.error} role="alert">
          {error}
        </p>
      ) : null}

      {/* Portail : hors du panneau latéral (contexte d’empilement à 55). */}
      {linking
        ? createPortal(
            <TeamFederationLinkDialog
              clubId={clubId}
              provider={provider}
              team={team}
              membersById={membersById}
              current={link}
              startEmpty={startEmpty}
              onClose={() => setLinking(false)}
              onLinked={() => void reload()}
            />,
            document.body,
          )
        : null}
    </section>
  );
}
