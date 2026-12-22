"use client";

import { useState } from "react";
import { useToast } from "@/components/ToastProvider";
import { WebPushPermissionRow } from "@/components/settings/WebPushPermissionRow";
import { useAuth } from "@/lib/firebase/AuthProvider";
import {
  DEFAULT_NOTIFICATION_PREFERENCES,
  preferenceOffWarning,
  type CoachSummaryTiming,
  type NotificationPreferences,
  type NotificationToggleKey,
} from "@/lib/firebase/notificationPreferences";
import { updateNotificationPreferences } from "@/lib/firebase/userService";
import { isChatMessagingLive } from "@/lib/featureFlags";
import panelStyles from "@/components/dashboard/DashboardPanel.module.css";
import shared from "@/components/settings/settingsShared.module.css";

const TOGGLE_ROWS: Array<{
  key: NotificationToggleKey;
  title: string;
  subtitle: string;
  /** Toggle inactif tant que cette préférence parente est coupée. */
  dependsOn?: NotificationToggleKey;
}> = [
  {
    key: "events",
    title: "Convocations et rappels",
    subtitle:
      "Nouvelle convocation, rappel 2 jours avant et le jour J, annulations",
  },
  {
    key: "weeklyDigest",
    title: "Récap de la semaine",
    subtitle: "Le dimanche soir : ton programme et les réponses attendues",
    dependsOn: "events",
  },
  {
    key: "rsvp",
    title: "Réponses aux convocations",
    subtitle:
      "Coachs : qui vient, qui ne vient pas. Parents : la réponse posée pour ton enfant",
  },
  {
    key: "rsvpTeammates",
    title: "Réponses des coéquipiers",
    subtitle: "Savoir qui vient aux entraînements et aux matchs",
    dependsOn: "rsvp",
  },
  {
    key: "announcements",
    title: "Annonces",
    subtitle: "À la publication d’une annonce",
  },
  {
    key: "fees",
    title: "Cotisations",
    subtitle: "Rappel chaque lundi soir",
  },
  {
    key: "standings",
    title: "Classement",
    subtitle: "Ton équipe a joué ou change de place au classement",
  },
  {
    key: "standingsClub",
    title: "Classements du club",
    subtitle: "Admins : les mêmes notifs pour toutes les équipes du club",
  },
  {
    key: "chat",
    title: "Messagerie",
    subtitle: "Nouveaux messages dans tes discussions",
  },
];

const COACH_SUMMARY_OPTIONS: Array<{ value: CoachSummaryTiming; label: string }> = [
  { value: "j2", label: "2 jours avant" },
  { value: "eve", label: "La veille au soir" },
  { value: "day", label: "Avec le rappel du jour J" },
];

function visibleToggleRows(chatLive: boolean, showClubStandings: boolean) {
  return TOGGLE_ROWS.filter(
    (row) =>
      (row.key !== "chat" || chatLive) &&
      (row.key !== "standingsClub" || showClubStandings),
  );
}

/**
 * Panneau préférences push (bureau + famille). [showCoachSummary] affiche
 * le moment du bilan des réponses (bureau : staff du club) ;
 * [showClubStandings] les classements de tout le club (admins).
 */
export function NotificationPreferencesSection({
  showCoachSummary = false,
  showClubStandings = false,
}: {
  showCoachSummary?: boolean;
  showClubStandings?: boolean;
} = {}) {
  const { user, profile, refreshProfile } = useAuth();
  const { showToast } = useToast();
  const [busyKey, setBusyKey] = useState<string | null>(null);
  const chatLive = isChatMessagingLive(profile);
  const toggleRows = visibleToggleRows(chatLive, showClubStandings);

  const prefs =
    profile?.notificationPreferences ?? DEFAULT_NOTIFICATION_PREFERENCES;

  async function setPreference(key: NotificationToggleKey, enabled: boolean) {
    // Opt-in (coéquipiers, classements du club) : pas de confirmation au retrait.
    if (!enabled && key !== "rsvpTeammates" && key !== "standingsClub") {
      const accepted = window.confirm(preferenceOffWarning(key));
      if (!accepted) return;
    }
    await savePreferences(key, { ...prefs, [key]: enabled });
  }

  async function savePreferences(
    busy: keyof NotificationPreferences,
    next: NotificationPreferences,
  ) {
    if (!user || !profile) return;
    setBusyKey(busy);
    try {
      await updateNotificationPreferences({
        uid: user.uid,
        preferences: next,
      });
      await refreshProfile();
      showToast("Préférence enregistrée.", "success");
    } catch {
      showToast("Impossible d’enregistrer la préférence.", "error");
    } finally {
      setBusyKey(null);
    }
  }

  return (
    <section className={`${panelStyles.panel} ${shared.group}`} data-tone="amber">
      <header className={shared.groupHeader}>
        <h2 className={shared.groupTitle}>Notifications</h2>
        <p className={shared.groupLead}>
          Choisis quels rappels tu reçois dans le navigateur et sur mobile.
        </p>
      </header>
      <ul className={shared.permissionList}>
        <WebPushPermissionRow />
        {toggleRows.map((row) => {
          const parentOff = row.dependsOn != null && !prefs[row.dependsOn];
          const enabled = prefs[row.key] && !parentOff;
          return (
            <li
              key={row.key}
              className={shared.permissionRow}
              data-child={row.dependsOn != null}
            >
              <div>
                <p className={shared.permissionLabel}>{row.title}</p>
                <p className={shared.permissionHint}>{row.subtitle}</p>
              </div>
              <label className={shared.toggle}>
                <span className={shared.toggleLabel}>
                  {enabled ? "Oui" : "Non"}
                </span>
                <input
                  type="checkbox"
                  role="switch"
                  checked={enabled}
                  disabled={busyKey === row.key || parentOff}
                  aria-label={row.title}
                  onChange={(event) =>
                    void setPreference(row.key, event.target.checked)
                  }
                />
                <span className={shared.toggleTrack} aria-hidden="true" />
              </label>
            </li>
          );
        })}
        {showCoachSummary ? (
          <li className={shared.permissionRow}>
            <div>
              <p className={shared.permissionLabel}>Bilan des réponses</p>
              <p className={shared.permissionHint}>
                Coachs : le décompte de qui vient, au moment choisi
              </p>
            </div>
            <select
              className={shared.select}
              value={prefs.coachSummaryTiming}
              aria-label="Moment du bilan des réponses"
              disabled={busyKey === "coachSummaryTiming" || !prefs.events}
              onChange={(event) =>
                void savePreferences("coachSummaryTiming", {
                  ...prefs,
                  coachSummaryTiming: event.target.value as CoachSummaryTiming,
                })
              }
            >
              {COACH_SUMMARY_OPTIONS.map((option) => (
                <option key={option.value} value={option.value}>
                  {option.label}
                </option>
              ))}
            </select>
          </li>
        ) : null}
      </ul>
    </section>
  );
}
