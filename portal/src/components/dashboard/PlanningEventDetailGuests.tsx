"use client";

import type { ClubEventView } from "@/lib/firebase/eventService";
import type { EventGuestRow } from "@/lib/planning/eventGuestRows";
import type { RsvpValue } from "@/lib/planning/localRsvp";
import { FamilyRsvpButtons } from "@/components/family/FamilyRsvpButtons";
import { MemberAvatar } from "@/components/dashboard/MemberAvatar";
import { GuestsIcon } from "@/components/dashboard/PlanningEventDetailIcons";
import { badgeLabel } from "@/lib/copy/badgeCopy";
import styles from "./PlanningEventDetailPanel.module.css";

type RsvpRowStatus = "yes" | "no" | "pending";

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

type PlanningEventDetailGuestsProps = {
  guestRows: EventGuestRow[];
  /** Événement affiché (avec override RSVP local appliqué). */
  displayEvent: ClubEventView;
  clubId?: string;
  /** Admin / coach autorisé : éditer le RSVP des convoqués. */
  canEditMemberRsvp: boolean;
  onRsvpUpdated?: () => void;
  /** Override RSVP local d'un convoqué (maintenu jusqu'au reload des données). */
  onLocalRsvp: (override: { memberId: string; value: RsvpValue } | null) => void;
};

/** Section RSVP du panneau : résumé + liste dédupliquée des convoqués. */
export function PlanningEventDetailGuests({
  guestRows,
  displayEvent,
  clubId,
  canEditMemberRsvp,
  onRsvpUpdated,
  onLocalRsvp,
}: PlanningEventDetailGuestsProps) {
  // Total / oui / non / attente alignés sur la liste dédupliquée.
  const guestYes = guestRows.filter((row) => row.status === "yes").length;
  const guestNo = guestRows.filter((row) => row.status === "no").length;
  const guestPending = guestRows.filter((row) => row.status === "pending").length;
  const guestTotal = guestRows.length;
  const guestSummary =
    guestTotal > 0
      ? `${guestTotal} convoqué${guestTotal > 1 ? "s" : ""} · ${guestYes} oui · ${guestNo} non · ${guestPending} en attente`
      : "Aucune convocation enregistrée";

  return (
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
                        onLocalRsvp(null);
                        return;
                      }
                      // Garde l’override jusqu’au reload (pas de flash
                      // ancien statut entre la callable et les données).
                      onLocalRsvp({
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
  );
}
