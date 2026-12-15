"use client";

import Link from "next/link";
import { useEffect, useLayoutEffect, useMemo, useState } from "react";
import type {
  ClubEventView,
  PlanningGuestDirectoryEntry,
  TeamOption,
} from "@/lib/firebase/eventService";
import {
  cancelClubEvent,
  cancelClubEventSeries,
  deleteClubEvent,
  deleteClubEventSeries,
  eventTypeLabel,
  formatDayHeading,
  formatEventTime,
  isFederationClubEvent,
} from "@/lib/firebase/eventService";
import {
  ANCHORED_POPOVER_FALLBACK_WIDTH_PX,
  computeAnchoredPosition,
  findEventBlockAnchor,
  type PopoverAnchorRect,
} from "@/lib/planning/anchoredPopoverPosition";
import { buildEventGuestRows } from "@/lib/planning/eventGuestRows";
import { colorForFilter } from "@/lib/planning/calendarColors";
import { withLocalRsvp, type RsvpValue } from "@/lib/planning/localRsvp";
import type { SetRsvpOverride } from "@/lib/planning/useOptimisticEventRsvp";
import { useOptionalPageLoad } from "@/components/common/PageLoadProvider";
import { FadeScrollArea } from "@/components/dashboard/FadeScrollArea";
import { FamilyRsvpButtons } from "@/components/family/FamilyRsvpButtons";
import { MemberAvatar } from "@/components/dashboard/MemberAvatar";
import { useToast } from "@/components/ToastProvider";
import { sendEventPush } from "@/lib/firebase/callableService";
import { badgeLabel } from "@/lib/copy/badgeCopy";
import { convocationsCopy } from "@/lib/copy/convocationsCopy";
import { eventEditCopy } from "@/lib/copy/eventEditCopy";
import { eventLifecycleCopy } from "@/lib/copy/eventLifecycleCopy";
import { federationCopy } from "@/lib/copy/federationCopy";
import { lineupCopy } from "@/lib/copy/lineupCopy";
import {
  federationProviderFromId,
  needsVenueNotice,
} from "@/lib/standings/standingsTypes";
import { useDialogA11y } from "@/lib/ui/useDialogA11y";
import panelStyles from "./DashboardPanel.module.css";
import styles from "./PlanningEventDetailPanel.module.css";

type RsvpRowStatus = "yes" | "no" | "pending";

/** Props du panneau détail événement. */
type PlanningEventDetailPanelProps = {
  event: ClubEventView;
  onClose: () => void;
  /** Ancrage viewport (bloc calendrier cliqué) ; sinon centrage / lookup DOM. */
  anchor?: PopoverAnchorRect | null;
  /** Couleur du bloc calendrier cliqué (pastille titre). */
  eventColor?: string | null;
  /** Équipes pour résoudre les coachs du roster. */
  teams?: TeamOption[];
  /** Annuaire noms / avatars indexé par id de fiche. */
  guestDirectory?: Record<string, PlanningGuestDirectoryEntry>;
  clubId?: string;
  /** Si fourni, affiche les boutons RSVP pour ce membre. */
  linkedMemberId?: string | null;
  onRsvpUpdated?: () => void;
  /**
   * Remonte la réponse locale à la page (calendrier mis à jour au clic) ;
   * `null` annule l'override (échec de la callable).
   */
  onRsvpOptimistic?: SetRsvpOverride;
  /** Affiche le bouton d'envoi de notification (coach / admin). */
  canSendPush?: boolean;
  /**
   * Si fourni, affiche « Gérer les convoqués » (coach de l'équipe / admin,
   * événement à venir lié à une équipe).
   */
  onManageConvocations?: () => void;
  /** Si fourni, affiche « Modifier » (date, heures, lieu, titre). */
  onEdit?: () => void;
  /** Lien « Préparer la séance » (coach d’un entraînement), sinon masqué. */
  prepareHref?: string | null;
  /** Lien « Compos » (coach d’un match de son équipe), sinon masqué. */
  lineupHref?: string | null;
  /** Admin / coach autorisé : éditer le RSVP des convoqués. */
  canEditMemberRsvp?: boolean;
  /**
   * Annuler / supprimer (manageEvents ou coach canCreateEvents sur
   * toutes les équipes). La suppression n’apparaît que pour un event manuel.
   */
  canManageLifecycle?: boolean;
  /** Après annulation ou suppression réussie (ferme le panneau + refresh). */
  onLifecycleDone?: () => void;
};

type LifecycleAction = "cancel" | "delete";
type LifecyclePrompt =
  | { action: LifecycleAction; step: "confirm" }
  | { action: LifecycleAction; step: "scope" };

function rsvpRowLabel(status: RsvpRowStatus): string {
  switch (status) {
    case "yes":
      return "Présent";
    case "no":
      return "Absent";
    default:
      return "En attente";
  }
}

function formatEventRange(event: ClubEventView): string {
  const dayLabel = formatDayHeading(new Date(event.startsAt));
  const start = formatEventTime(event.startsAt);
  const end = formatEventTime(event.endsAt);
  return `${dayLabel} · ${start} – ${end}`;
}

function resolveSwatchColor(
  event: ClubEventView,
  eventColor: string | null | undefined,
): string {
  const trimmed = eventColor?.trim();
  if (trimmed) return trimmed;
  const firstTeamId = event.teamIds[0];
  if (firstTeamId) return colorForFilter("team", firstTeamId);
  return "var(--tone-blue)";
}

/** Détail lecture seule d'un événement avec stats et liste RSVP. */
export function PlanningEventDetailPanel({
  event,
  onClose,
  anchor = null,
  eventColor = null,
  teams = [],
  guestDirectory = {},
  clubId,
  linkedMemberId,
  onRsvpUpdated,
  onRsvpOptimistic,
  canSendPush = false,
  onManageConvocations,
  onEdit,
  prepareHref = null,
  lineupHref = null,
  canEditMemberRsvp = false,
  canManageLifecycle = false,
  onLifecycleDone,
}: PlanningEventDetailPanelProps) {
  const { showToast } = useToast();
  const pageLoad = useOptionalPageLoad();
  const [sendingPush, setSendingPush] = useState(false);
  const [lifecyclePrompt, setLifecyclePrompt] =
    useState<LifecyclePrompt | null>(null);
  const [lifecycleBusy, setLifecycleBusy] = useState(false);
  const panelRef = useDialogA11y({ onClose });
  const [resolvedAnchor, setResolvedAnchor] = useState<PopoverAnchorRect | null>(
    anchor,
  );
  const [position, setPosition] = useState<{
    left: number;
    top: number;
    side: "left" | "right";
  } | null>(() => {
    if (typeof window === "undefined" || !anchor) return null;
    return computeAnchoredPosition(
      anchor,
      ANCHORED_POPOVER_FALLBACK_WIDTH_PX,
      420,
    );
  });
  const [localRsvp, setLocalRsvp] = useState<{
    memberId: string;
    value: RsvpValue;
  } | null>(null);

  const showRsvpFooter = Boolean(clubId && linkedMemberId);
  const swatchColor = resolveSwatchColor(event, eventColor);

  useEffect(() => {
    setLocalRsvp(null);
    setLifecyclePrompt(null);
    setLifecycleBusy(false);
  }, [event.id]);

  useEffect(() => {
    if (!localRsvp) return;
    const persisted = (
      event.rsvpByMemberId[localRsvp.memberId] ?? ""
    ).toLowerCase();
    if (persisted === localRsvp.value) setLocalRsvp(null);
  }, [event.rsvpByMemberId, localRsvp]);

  const displayEvent = useMemo(() => {
    if (!localRsvp) return event;
    return withLocalRsvp(event, [localRsvp.memberId], localRsvp.value);
  }, [event, localRsvp]);

  const guestRows = useMemo(
    () =>
      buildEventGuestRows({
        event: displayEvent,
        teams,
        directory: guestDirectory,
      }),
    [displayEvent, teams, guestDirectory],
  );

  useLayoutEffect(() => {
    if (anchor) {
      setResolvedAnchor(anchor);
      return;
    }
    setResolvedAnchor(findEventBlockAnchor(event.id));
  }, [anchor, event.id]);

  useLayoutEffect(() => {
    function updatePosition() {
      if (!resolvedAnchor) {
        setPosition(null);
        return;
      }
      const panel = panelRef.current;
      const width = panel?.offsetWidth || ANCHORED_POPOVER_FALLBACK_WIDTH_PX;
      const height = panel?.offsetHeight || 420;
      setPosition(computeAnchoredPosition(resolvedAnchor, width, height));
    }
    updatePosition();
    window.addEventListener("resize", updatePosition);
    return () => window.removeEventListener("resize", updatePosition);
  }, [resolvedAnchor, event.id, guestRows.length, showRsvpFooter]);

  const anchored = Boolean(resolvedAnchor && position);
  // Total / oui / non / attente alignés sur la liste dédupliquée.
  const guestYes = guestRows.filter((row) => row.status === "yes").length;
  const guestNo = guestRows.filter((row) => row.status === "no").length;
  const guestPending = guestRows.filter((row) => row.status === "pending").length;
  const guestTotal = guestRows.length;
  const guestSummary =
    guestTotal > 0
      ? `${guestTotal} convoqué${guestTotal > 1 ? "s" : ""} · ${guestYes} oui · ${guestNo} non · ${guestPending} en attente`
      : "Aucune convocation enregistrée";

  function handleRsvpOptimistic(value: RsvpValue | null) {
    if (!linkedMemberId) return;
    setLocalRsvp(value ? { memberId: linkedMemberId, value } : null);
    onRsvpOptimistic?.(event.id, [linkedMemberId], value);
  }

  function handleRsvpPersisted() {
    onRsvpUpdated?.();
  }

  async function handleSendPush() {
    if (!clubId || sendingPush) return;
    setSendingPush(true);
    try {
      const result = await sendEventPush({
        clubId,
        eventId: event.id,
      });
      showToast(
        `Notification envoyée (${result.recipientCount} destinataire${result.recipientCount > 1 ? "s" : ""})`,
        "success",
      );
    } catch (error) {
      const message =
        error instanceof Error ? error.message : "Envoi impossible";
      showToast(message, "error");
    } finally {
      setSendingPush(false);
    }
  }

  const canDeleteEvent =
    canManageLifecycle && clubId && !isFederationClubEvent(event);
  const showLifecycleActions = canManageLifecycle && Boolean(clubId);
  const venueNoticeProvider = federationProviderFromId(event.source);
  const showVenueNotice =
    canManageLifecycle &&
    needsVenueNotice(event) &&
    venueNoticeProvider !== null;

  function beginLifecycle(action: LifecycleAction) {
    if (!clubId || lifecycleBusy) return;
    if (event.seriesId) {
      setLifecyclePrompt({ action, step: "scope" });
      return;
    }
    setLifecyclePrompt({ action, step: "confirm" });
  }

  async function runLifecycle(
    action: LifecycleAction,
    scope: "single" | "series",
  ) {
    if (!clubId || lifecycleBusy) return;
    setLifecycleBusy(true);
    try {
      if (action === "cancel") {
        if (scope === "series" && event.seriesId) {
          const count = await cancelClubEventSeries({
            clubId,
            seriesId: event.seriesId,
            title: event.title,
          });
          showToast(eventLifecycleCopy.cancelSeriesSuccess(count), "success");
        } else {
          await cancelClubEvent({
            clubId,
            eventId: event.id,
            title: event.title,
          });
          showToast(eventLifecycleCopy.cancelSuccess, "success");
        }
      } else if (scope === "series" && event.seriesId) {
        const count = await deleteClubEventSeries({
          clubId,
          seriesId: event.seriesId,
          title: event.title,
        });
        showToast(eventLifecycleCopy.deleteSeriesSuccess(count), "success");
      } else {
        await deleteClubEvent({
          clubId,
          eventId: event.id,
          title: event.title,
          source: event.source,
        });
        showToast(eventLifecycleCopy.deleteSuccess, "success");
      }
      setLifecyclePrompt(null);
      onLifecycleDone?.();
    } catch (error) {
      const fallback =
        action === "cancel"
          ? eventLifecycleCopy.cancelFailed
          : eventLifecycleCopy.deleteFailed;
      const message = error instanceof Error ? error.message : fallback;
      showToast(message === "federation_event_not_deletable" ? fallback : message, "error");
    } finally {
      setLifecycleBusy(false);
    }
  }

  return (
    <div
      className={styles.backdrop}
      data-anchored={anchored ? "true" : "false"}
      role="presentation"
      onClick={onClose}
    >
      <div
        ref={panelRef}
        className={`${panelStyles.panel} ${styles.panel}`}
        data-tone="cyan"
        data-side={position?.side ?? "center"}
        role="dialog"
        aria-modal="true"
        aria-labelledby="event-detail-title"
        style={
          anchored && position
            ? { left: position.left, top: position.top }
            : undefined
        }
        onClick={(mouseEvent) => mouseEvent.stopPropagation()}
      >
        <header className={styles.header}>
          <button
            type="button"
            className={styles.closeButton}
            onClick={onClose}
            aria-label="Fermer le détail"
          >
            ×
          </button>
          <div className={styles.titleRow}>
            <span
              className={styles.typeSwatch}
              style={{ background: swatchColor }}
              aria-hidden="true"
            />
            <div className={styles.titleBlock}>
              <p className={styles.eyebrow}>{eventTypeLabel(event.type)}</p>
              <h2 id="event-detail-title" className={styles.title}>
                {event.title}
              </h2>
              <p className={styles.when}>{formatEventRange(event)}</p>
            </div>
          </div>
        </header>

        <FadeScrollArea
          className={styles.bodyScroll}
          viewportClassName={styles.body}
        >
          {event.teamLabels.length > 0 ? (
            <div className={styles.metaRow}>
              <span className={styles.metaIcon} aria-hidden="true">
                <TeamIcon />
              </span>
              <div>
                <p className={styles.metaLabel}>Équipe(s)</p>
                <p className={styles.metaValue}>{event.teamLabels.join(", ")}</p>
              </div>
            </div>
          ) : null}

          {event.location ? (
            <div className={styles.metaRow}>
              <span className={styles.metaIcon} aria-hidden="true">
                <LocationIcon />
              </span>
              <div>
                <p className={styles.metaLabel}>Lieu</p>
                <p className={styles.metaValue}>{event.location}</p>
              </div>
            </div>
          ) : null}

          {showVenueNotice && venueNoticeProvider ? (
            <div className={styles.metaRow}>
              <span className={styles.metaIcon} aria-hidden="true">
                <LocationIcon />
              </span>
              <div>
                <p className={styles.metaLabel}>Lieu</p>
                <p className={styles.metaHint}>
                  {federationCopy.venueToFill(venueNoticeProvider)}
                </p>
              </div>
            </div>
          ) : null}

          <section className={styles.guestsSection} aria-label="Réponses RSVP">
            <div className={styles.guestsHeader}>
              <span className={styles.metaIcon} aria-hidden="true">
                <GuestsIcon />
              </span>
              <p className={styles.guestsSummary}>{guestSummary}</p>
            </div>

            {guestRows.length > 0 ? (
              <ul className={styles.rsvpList}>
                {guestRows.map((row) => (
                  <li key={row.key} className={styles.rsvpRow}>
                    <span className={styles.avatarWrap}>
                      <MemberAvatar
                        displayName={row.name}
                        avatarUrl={row.avatarUrl}
                        hasLinkedAccount
                        size="xs"
                        tone="offwhite"
                      />
                      <span
                        className={styles.rsvpStatusBadge}
                        data-status={row.status}
                        title={rsvpRowLabel(row.status)}
                        aria-label={rsvpRowLabel(row.status)}
                      >
                        {row.status === "yes"
                          ? "✓"
                          : row.status === "no"
                            ? "×"
                            : "·"}
                      </span>
                    </span>
                    <div className={styles.rsvpIdentity}>
                      <span className={styles.rsvpName}>{row.name}</span>
                      {row.badge ? (
                        <span className={styles.rsvpRole}>
                          {badgeLabel(row.badge)}
                        </span>
                      ) : null}
                    </div>
                    {canEditMemberRsvp && clubId ? (
                      <div className={styles.staffRsvpEdit}>
                        <FamilyRsvpButtons
                          clubId={clubId}
                          event={displayEvent}
                          memberId={row.audienceId}
                          forceShow
                          onOptimisticChange={(value) => {
                            if (!value) {
                              setLocalRsvp(null);
                              return;
                            }
                            // Garde l’override jusqu’au reload (pas de flash
                            // ancien statut entre la callable et les données).
                            setLocalRsvp({
                              memberId: row.audienceId,
                              value,
                            });
                          }}
                          onUpdated={() => {
                            onRsvpUpdated?.();
                          }}
                        />
                      </div>
                    ) : null}
                  </li>
                ))}
              </ul>
            ) : null}
          </section>

          {onEdit ||
          onManageConvocations ||
          prepareHref ||
          lineupHref ||
          (canSendPush && clubId) ||
          showLifecycleActions ? (
            <div className={styles.pushActions}>
              {prepareHref ? (
                <Link className={styles.pushButton} href={prepareHref}>
                  Préparer la séance
                </Link>
              ) : null}
              {lineupHref ? (
                <Link
                  className={styles.pushButton}
                  href={lineupHref}
                  onClick={() => pageLoad?.beginPageLoad(lineupHref)}
                >
                  {lineupCopy.actionShort}
                </Link>
              ) : null}
              {canSendPush && clubId ? (
                <button
                  type="button"
                  className={styles.pushButton}
                  disabled={sendingPush}
                  onClick={() => void handleSendPush()}
                >
                  {sendingPush ? "Envoi…" : "Envoyer une notification"}
                </button>
              ) : null}
              {onEdit || onManageConvocations ? (
                <div className={styles.modActionsRow}>
                  {onEdit ? (
                    <button
                      type="button"
                      className={styles.pushButton}
                      onClick={onEdit}
                    >
                      {eventEditCopy.editAction}
                    </button>
                  ) : null}
                  {onManageConvocations ? (
                    <button
                      type="button"
                      className={styles.pushButton}
                      onClick={onManageConvocations}
                    >
                      {convocationsCopy.manageActionShort}
                    </button>
                  ) : null}
                </div>
              ) : null}
              {showLifecycleActions && !lifecyclePrompt ? (
                <div className={styles.modActionsRow}>
                  <button
                    type="button"
                    className={`${styles.pushButton} ${styles.dangerButton}`}
                    disabled={lifecycleBusy}
                    onClick={() => beginLifecycle("cancel")}
                  >
                    {eventLifecycleCopy.cancelAction}
                  </button>
                  {canDeleteEvent ? (
                    <button
                      type="button"
                      className={`${styles.pushButton} ${styles.dangerButton}`}
                      disabled={lifecycleBusy}
                      onClick={() => beginLifecycle("delete")}
                    >
                      {eventLifecycleCopy.deleteAction}
                    </button>
                  ) : null}
                </div>
              ) : null}
              {lifecyclePrompt ? (
                <div
                  className={styles.lifecyclePrompt}
                  role="group"
                  aria-label={
                    lifecyclePrompt.action === "cancel"
                      ? eventLifecycleCopy.cancelTitle
                      : eventLifecycleCopy.deleteTitle
                  }
                >
                  <p className={styles.lifecycleTitle}>
                    {lifecyclePrompt.step === "scope"
                      ? lifecyclePrompt.action === "cancel"
                        ? eventLifecycleCopy.cancelSeriesTitle
                        : eventLifecycleCopy.deleteSeriesTitle
                      : lifecyclePrompt.action === "cancel"
                        ? eventLifecycleCopy.cancelTitle
                        : eventLifecycleCopy.deleteTitle}
                  </p>
                  <p className={styles.lifecycleBody}>
                    {lifecyclePrompt.step === "scope"
                      ? lifecyclePrompt.action === "cancel"
                        ? eventLifecycleCopy.cancelSeriesBody
                        : eventLifecycleCopy.deleteSeriesBody
                      : lifecyclePrompt.action === "cancel"
                        ? eventLifecycleCopy.cancelBody
                        : eventLifecycleCopy.deleteBody}
                  </p>
                  <div className={styles.lifecycleActions}>
                    <button
                      type="button"
                      className={styles.pushButton}
                      disabled={lifecycleBusy}
                      onClick={() => setLifecyclePrompt(null)}
                    >
                      {eventLifecycleCopy.back}
                    </button>
                    {lifecyclePrompt.step === "scope" ? (
                      <>
                        <button
                          type="button"
                          className={`${styles.pushButton} ${styles.dangerButton}`}
                          disabled={lifecycleBusy}
                          onClick={() =>
                            void runLifecycle(lifecyclePrompt.action, "single")
                          }
                        >
                          {lifecycleBusy
                            ? eventLifecycleCopy.working
                            : eventLifecycleCopy.thisEventOnly}
                        </button>
                        <button
                          type="button"
                          className={`${styles.pushButton} ${styles.dangerButton}`}
                          disabled={lifecycleBusy}
                          onClick={() =>
                            void runLifecycle(lifecyclePrompt.action, "series")
                          }
                        >
                          {lifecycleBusy
                            ? eventLifecycleCopy.working
                            : eventLifecycleCopy.wholeSeries}
                        </button>
                      </>
                    ) : (
                      <button
                        type="button"
                        className={`${styles.pushButton} ${styles.dangerButton}`}
                        disabled={lifecycleBusy}
                        onClick={() =>
                          void runLifecycle(lifecyclePrompt.action, "single")
                        }
                      >
                        {lifecycleBusy
                          ? eventLifecycleCopy.working
                          : lifecyclePrompt.action === "cancel"
                            ? eventLifecycleCopy.confirmCancel
                            : eventLifecycleCopy.confirmDelete}
                      </button>
                    )}
                  </div>
                </div>
              ) : null}
            </div>
          ) : null}
        </FadeScrollArea>

        {showRsvpFooter && clubId && linkedMemberId ? (
          <footer className={styles.rsvpFooter}>
            <FamilyRsvpButtons
              clubId={clubId}
              event={displayEvent}
              memberId={linkedMemberId}
              onOptimisticChange={handleRsvpOptimistic}
              onUpdated={handleRsvpPersisted}
              variant="footer"
            />
          </footer>
        ) : null}
      </div>
    </div>
  );
}

function TeamIcon() {
  return (
    <svg viewBox="0 0 256 256" width="18" height="18" fill="currentColor">
      <path d="M244.8 150.4a8 8 0 0 1-11.2-1.6A51.6 51.6 0 0 0 192 128a8 8 0 0 1 0-16 24 24 0 1 0-23.24-30 8 8 0 1 1-15.5-4A40 40 0 1 1 192 128a67.94 67.94 0 0 1 41.6 30.4 8 8 0 0 1-1.6 11.2ZM95.24 78a8 8 0 0 1-15.5 4A24 24 0 1 0 56 112a8 8 0 0 1 0 16 51.6 51.6 0 0 0-41.6 20.8 8 8 0 0 1-12.8-9.6A67.94 67.94 0 0 1 56 112a40 40 0 1 1 39.24-34ZM168 160a8 8 0 0 0-8-8H96a8 8 0 0 0-8 8 40 40 0 0 0 80 0Zm-16.1 16.4A24.06 24.06 0 0 1 128 192a24.06 24.06 0 0 1-23.9-15.6 56.27 56.27 0 0 1 47.8 0Z" />
    </svg>
  );
}

function LocationIcon() {
  return (
    <svg viewBox="0 0 256 256" width="18" height="18" fill="currentColor">
      <path d="M128 16a88.1 88.1 0 0 0-88 88c0 75.3 80 132.17 83.41 134.55a8 8 0 0 0 9.18 0C136 236.17 216 179.3 216 104a88.1 88.1 0 0 0-88-88Zm0 56a32 32 0 1 1-32 32 32 32 0 0 1 32-32Z" />
    </svg>
  );
}

function GuestsIcon() {
  return (
    <svg viewBox="0 0 256 256" width="18" height="18" fill="currentColor">
      <path d="M117.25 157.92a60 60 0 1 0-66.5 0 95.83 95.83 0 0 0-47.22 37.71 8 8 0 1 0 13.4 8.74 80 80 0 0 1 134.14 0 8 8 0 0 0 13.4-8.74 95.83 95.83 0 0 0-47.22-37.71ZM40 108a44 44 0 1 1 44 44 44.05 44.05 0 0 1-44-44Zm210.53 97.41a8 8 0 0 1-11.12 2.79A80 80 0 0 0 172 168a8 8 0 0 1 0-16 44 44 0 1 0-16.34-84.87 8 8 0 1 1-5.94-14.85 60 60 0 0 1 55.53 105.64 95.83 95.83 0 0 1 47.22 37.71 8 8 0 0 1-1.94 11.12Z" />
    </svg>
  );
}
