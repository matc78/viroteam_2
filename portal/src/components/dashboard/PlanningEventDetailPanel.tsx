"use client";

import { useEffect, useLayoutEffect, useMemo, useState } from "react";
import type {
  ClubEventView,
  PlanningGuestDirectoryEntry,
  TeamOption,
} from "@/lib/firebase/eventService";
import {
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
import { FadeScrollArea } from "@/components/dashboard/FadeScrollArea";
import { FamilyRsvpButtons } from "@/components/family/FamilyRsvpButtons";
import { useToast } from "@/components/ToastProvider";
import { sendEventPush } from "@/lib/firebase/callableService";
import { federationCopy } from "@/lib/copy/federationCopy";
import {
  federationProviderFromId,
  needsVenueNotice,
} from "@/lib/standings/standingsTypes";
import { useDialogA11y } from "@/lib/ui/useDialogA11y";
import { useEventDetailLifecycle } from "@/components/dashboard/useEventDetailLifecycle";
import { PlanningEventDetailGuests } from "@/components/dashboard/PlanningEventDetailGuests";
import { PlanningEventDetailActions } from "@/components/dashboard/PlanningEventDetailActions";
import { LocationIcon, TeamIcon } from "@/components/dashboard/PlanningEventDetailIcons";
import panelStyles from "./DashboardPanel.module.css";
import styles from "./PlanningEventDetailPanel.module.css";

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
  const [sendingPush, setSendingPush] = useState(false);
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
  const {
    lifecyclePrompt,
    lifecycleBusy,
    beginLifecycle,
    runLifecycle,
    dismissLifecycle,
  } = useEventDetailLifecycle({ event, clubId, onLifecycleDone });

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

  const canDeleteEvent = Boolean(
    canManageLifecycle && clubId && !isFederationClubEvent(event),
  );
  const showLifecycleActions = canManageLifecycle && Boolean(clubId);
  const venueNoticeProvider = federationProviderFromId(event.source);
  const showVenueNotice =
    canManageLifecycle &&
    needsVenueNotice(event) &&
    venueNoticeProvider !== null;
  const showRsvpStaffEdit = canEditMemberRsvp && Boolean(clubId);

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

          <PlanningEventDetailGuests
            guestRows={guestRows}
            displayEvent={displayEvent}
            clubId={clubId}
            canEditMemberRsvp={showRsvpStaffEdit}
            onRsvpUpdated={handleRsvpPersisted}
            onLocalRsvp={setLocalRsvp}
          />

          <PlanningEventDetailActions
            prepareHref={prepareHref}
            lineupHref={lineupHref}
            canSendPush={canSendPush && Boolean(clubId)}
            sendingPush={sendingPush}
            onSendPush={() => void handleSendPush()}
            onEdit={onEdit}
            onManageConvocations={onManageConvocations}
            showLifecycleActions={showLifecycleActions}
            canDeleteEvent={canDeleteEvent}
            lifecycleBusy={lifecycleBusy}
            lifecyclePrompt={lifecyclePrompt}
            onBeginLifecycle={beginLifecycle}
            onRunLifecycle={(action, scope) => void runLifecycle(action, scope)}
            onDismissLifecycle={dismissLifecycle}
          />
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
