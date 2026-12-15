"use client";

import type { ComponentProps } from "react";
import { PlanningEventDetailPanel } from "@/components/dashboard/PlanningEventDetailPanel";
import { EventConvocationsDialog } from "@/components/dashboard/EventConvocationsDialog";
import { EventDetailsEditDialog } from "@/components/dashboard/EventDetailsEditDialog";
import { PlanningNewEventDialog } from "@/components/dashboard/PlanningNewEventDialog";
import type { CreateEventDraft } from "@/components/dashboard/PlanningCalendar";
import type { ClubEventView } from "@/lib/firebase/eventService";
import type { PopoverAnchorRect } from "@/lib/planning/anchoredPopoverPosition";
import type { SetRsvpOverride } from "@/lib/planning/useOptimisticEventRsvp";
import type { useAuth } from "@/lib/firebase/AuthProvider";

type DetailPanelProps = ComponentProps<typeof PlanningEventDetailPanel>;
type ConvocationsDialogProps = ComponentProps<typeof EventConvocationsDialog>;
type NewEventDialogProps = ComponentProps<typeof PlanningNewEventDialog>;
type ActiveClub = ReturnType<typeof useAuth>["activeClub"];

type PlanningPageDialogsProps = {
  /** Club actif (id, lieux d'entraînement) ; `null` avant chargement. */
  club: ActiveClub;
  // — Panneau détail —
  selectedEvent: ClubEventView | null;
  selectedEventAnchor: PopoverAnchorRect | null;
  selectedEventColor: string | null;
  onCloseSelectedEvent: () => void;
  /** Droits déjà calculés par la page pour l'événement sélectionné. */
  canSendPush: boolean;
  canEditMemberRsvp: boolean;
  canManageConvocations: boolean;
  canEditEvent: boolean;
  prepareHref: string | null;
  /** Lien « Compos » du match sélectionné (coach de son équipe), sinon `null`. */
  lineupHref: string | null;
  /** Équipes scoped (roster du panneau détail). */
  scopedTeams: DetailPanelProps["teams"];
  linkedMemberId: string | null;
  onRsvpOptimistic: SetRsvpOverride;
  onRsvpUpdated: () => void;
  onOpenEdit: (event: ClubEventView) => void;
  onOpenConvocations: (event: ClubEventView) => void;
  onLifecycleDone: () => void;
  // — Dialog édition —
  editedEvent: ClubEventView | null;
  onCloseEditedEvent: () => void;
  /** Après sauvegarde (édition / convoqués) : refresh de la page. */
  onSaved: () => void;
  // — Dialog convoqués —
  convocationsEvent: ClubEventView | null;
  onCloseConvocations: () => void;
  /** Données page planning chargées (requis pour les convoqués). */
  hasData: boolean;
  /** Toutes les équipes du club (dialog convoqués). */
  teams: ConvocationsDialogProps["teams"];
  guestDirectory: ConvocationsDialogProps["directory"];
  // — Dialog création —
  createEventDraft: CreateEventDraft | null;
  canCreate: boolean;
  creatorId: string | null;
  creatableTeams: NewEventDialogProps["teams"];
  categories: NewEventDialogProps["categories"];
  people: NewEventDialogProps["people"];
  seasonEndDate: NewEventDialogProps["seasonEndDate"];
  onCloseCreate: () => void;
  onCreated: () => void;
};

/**
 * Dialogues et panneau de la page planning : détail événement, édition des
 * infos, gestion des convoqués, création. Chaque bloc est rendu si son état
 * d'ouverture et son droit le permettent ; les droits sont déjà câblés par
 * la page.
 */
export function PlanningPageDialogs({
  club,
  selectedEvent,
  selectedEventAnchor,
  selectedEventColor,
  onCloseSelectedEvent,
  canSendPush,
  canEditMemberRsvp,
  canManageConvocations,
  canEditEvent,
  prepareHref,
  lineupHref,
  scopedTeams,
  linkedMemberId,
  onRsvpOptimistic,
  onRsvpUpdated,
  onOpenEdit,
  onOpenConvocations,
  onLifecycleDone,
  editedEvent,
  onCloseEditedEvent,
  onSaved,
  convocationsEvent,
  onCloseConvocations,
  hasData,
  teams,
  guestDirectory,
  createEventDraft,
  canCreate,
  creatorId,
  creatableTeams,
  categories,
  people,
  seasonEndDate,
  onCloseCreate,
  onCreated,
}: PlanningPageDialogsProps) {
  const clubId = club?.id;

  return (
    <>
      {selectedEvent ? (
        <PlanningEventDetailPanel
          event={selectedEvent}
          anchor={selectedEventAnchor}
          eventColor={selectedEventColor}
          teams={scopedTeams}
          guestDirectory={guestDirectory}
          onClose={onCloseSelectedEvent}
          clubId={clubId}
          linkedMemberId={linkedMemberId}
          onRsvpOptimistic={onRsvpOptimistic}
          onRsvpUpdated={onRsvpUpdated}
          canSendPush={canSendPush}
          canEditMemberRsvp={canEditMemberRsvp}
          prepareHref={prepareHref}
          lineupHref={lineupHref}
          onManageConvocations={
            canManageConvocations
              ? () => onOpenConvocations(selectedEvent)
              : undefined
          }
          onEdit={canEditEvent ? () => onOpenEdit(selectedEvent) : undefined}
          canManageLifecycle={canEditEvent}
          onLifecycleDone={onLifecycleDone}
        />
      ) : null}

      {editedEvent && club ? (
        <EventDetailsEditDialog
          clubId={club.id}
          event={editedEvent}
          practiceLocations={club.practiceLocations}
          onClose={onCloseEditedEvent}
          onSaved={onSaved}
        />
      ) : null}

      {convocationsEvent && club && hasData ? (
        <EventConvocationsDialog
          clubId={club.id}
          event={convocationsEvent}
          teams={teams}
          directory={guestDirectory}
          onClose={onCloseConvocations}
          onSaved={onSaved}
        />
      ) : null}

      {createEventDraft && club && creatorId && canCreate ? (
        <PlanningNewEventDialog
          day={createEventDraft.day}
          initialStartTime={createEventDraft.startTime}
          initialEndTime={createEventDraft.endTime}
          anchor={createEventDraft.anchor}
          clubId={club.id}
          creatorId={creatorId}
          teams={creatableTeams}
          categories={categories}
          people={people}
          practiceLocations={club.practiceLocations}
          seasonEndDate={seasonEndDate}
          onClose={onCloseCreate}
          onCreated={onCreated}
        />
      ) : null}
    </>
  );
}
