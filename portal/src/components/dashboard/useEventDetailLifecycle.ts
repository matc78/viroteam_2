"use client";

import { useEffect, useState } from "react";
import type { ClubEventView } from "@/lib/firebase/eventService";
import {
  cancelClubEvent,
  cancelClubEventSeries,
  deleteClubEvent,
  deleteClubEventSeries,
} from "@/lib/firebase/eventService";
import { useToast } from "@/components/ToastProvider";
import { eventLifecycleCopy } from "@/lib/copy/eventLifecycleCopy";

export type LifecycleAction = "cancel" | "delete";
export type LifecyclePrompt =
  | { action: LifecycleAction; step: "confirm" }
  | { action: LifecycleAction; step: "scope" };

type UseEventDetailLifecycleParams = {
  event: ClubEventView;
  clubId?: string;
  onLifecycleDone?: () => void;
};

/**
 * Cycle de vie lecture du panneau : annulation / suppression d'un événement
 * (single ou série), avec confirmation en deux temps (confirm / scope).
 */
export function useEventDetailLifecycle({
  event,
  clubId,
  onLifecycleDone,
}: UseEventDetailLifecycleParams) {
  const { showToast } = useToast();
  const [lifecyclePrompt, setLifecyclePrompt] =
    useState<LifecyclePrompt | null>(null);
  const [lifecycleBusy, setLifecycleBusy] = useState(false);

  useEffect(() => {
    setLifecyclePrompt(null);
    setLifecycleBusy(false);
  }, [event.id]);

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

  function dismissLifecycle() {
    setLifecyclePrompt(null);
  }

  return {
    lifecyclePrompt,
    lifecycleBusy,
    beginLifecycle,
    runLifecycle,
    dismissLifecycle,
  };
}
