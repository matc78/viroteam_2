"use client";

import { useEffect, useRef, useState } from "react";
import { setEventRsvp } from "@/lib/firebase/callableService";
import type { ClubEventView } from "@/lib/firebase/eventService";
import {
  SegmentedChoice,
  type SegmentedOption,
} from "@/components/ui/SegmentedChoice";
import styles from "./FamilyRsvpButtons.module.css";

type RsvpValue = "yes" | "maybe" | "no";

type FamilyRsvpButtonsProps = {
  clubId: string;
  event: ClubEventView;
  /** Id de fiche (= uid si liée) : clé de `teamMemberIds` et `rsvp`. */
  memberId: string;
  /** Mise à jour locale immédiate (sans reload parent). */
  onOptimisticChange?: (value: RsvpValue | null) => void;
  /** Appelé une fois après persistance réussie (resync parent). */
  onUpdated?: (value: RsvpValue) => void;
  /** `footer` : barre style popover « Tu viens ? ». */
  variant?: "default" | "footer";
  /**
   * Affiche les boutons même si le membre n’est pas dans `teamMemberIds`
   * (ex. coach listé pour édition staff du RSVP).
   */
  forceShow?: boolean;
  /** `sm` : version compacte (lignes de liste). */
  size?: "sm" | "md";
};

const OPTIONS: ReadonlyArray<SegmentedOption<RsvpValue>> = [
  { value: "yes", label: "Oui", tone: "success" },
  { value: "maybe", label: "Peut-être", tone: "warning" },
  { value: "no", label: "Non", tone: "danger" },
];

function isRsvpValue(value: string): value is RsvpValue {
  return value === "yes" || value === "maybe" || value === "no";
}

/** Boutons RSVP Oui / Peut-être / Non pour la fiche cible. */
export function FamilyRsvpButtons({
  clubId,
  event,
  memberId,
  onOptimisticChange,
  onUpdated,
  variant = "default",
  forceShow = false,
  size = "md",
}: FamilyRsvpButtonsProps) {
  const current = event.rsvpByMemberId[memberId] ?? "";

  const [error, setError] = useState<string | null>(null);
  const [localValue, setLocalValue] = useState(current);
  const [busy, setBusy] = useState(false);
  const inFlightRef = useRef(false);

  useEffect(() => {
    setLocalValue(current);
  }, [current]);

  async function handleSelect(value: RsvpValue) {
    if (localValue === value || inFlightRef.current) return;

    const previous = localValue;
    inFlightRef.current = true;
    // Sélection immédiate (optimistic) ; pas de `disabled` sur les boutons
    // pour garder le même ressenti que l’app pendant l’écriture.
    setLocalValue(value);
    setBusy(true);
    setError(null);
    onOptimisticChange?.(value);

    try {
      await setEventRsvp({
        clubId,
        eventId: event.id,
        memberId,
        value,
      });
      onUpdated?.(value);
    } catch (err: unknown) {
      setLocalValue(previous);
      setError(
        err instanceof Error
          ? err.message
          : "Impossible d’enregistrer la réponse.",
      );
      onOptimisticChange?.(isRsvpValue(previous) ? previous : null);
    } finally {
      inFlightRef.current = false;
      setBusy(false);
    }
  }

  const invited =
    forceShow ||
    event.teamMemberIds.length === 0 ||
    event.teamMemberIds.includes(memberId);
  if (!invited) return null;

  return (
    <div
      className={styles.wrap}
      data-variant={variant}
    >
      {variant === "footer" ? (
        <span className={styles.prompt}>Tu viens ?</span>
      ) : null}
      <SegmentedChoice
        options={OPTIONS}
        value={isRsvpValue(localValue) ? localValue : null}
        onSelect={(value) => void handleSelect(value)}
        ariaLabel="Réponse à la convocation"
        busy={busy}
        size={variant === "footer" ? "sm" : size}
      />
      {error ? (
        <p className={styles.error} role="alert">
          {error}
        </p>
      ) : null}
    </div>
  );
}
