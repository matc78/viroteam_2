"use client";

import { useMemo } from "react";
import { DashboardPageIntro } from "@/components/dashboard/DashboardPageIntro";
import { AccountExitSection } from "@/components/settings/AccountExitSection";
import { AccountSettingsSection } from "@/components/settings/AccountSettingsSection";
import { MyClubsSection } from "@/components/settings/MyClubsSection";
import { NotificationPreferencesSection } from "@/components/settings/NotificationPreferencesSection";
import { useAuth } from "@/lib/firebase/AuthProvider";
import transitionStyles from "@/components/dashboard/DashboardPageTransition.module.css";
import shared from "@/components/settings/settingsShared.module.css";

/**
 * Paramètres globaux du compte (bureau `/account` + famille `/family/settings`) :
 * compte, notifications, puis la liste des clubs ; sortie en bas de page.
 */
export function AccountPageContent({ eyebrow }: { eyebrow: string }) {
  const { accessByClub } = useAuth();

  // Bilan des réponses : utile seulement à l’encadrement (un droit, ou coach
  // d’une équipe) d’au moins un club.
  const isStaffSomewhere = useMemo(
    () => Object.values(accessByClub).some((access) => access.isStaff),
    [accessByClub],
  );

  const isAdminSomewhere = useMemo(
    () => Object.values(accessByClub).some((access) => access.isAdmin),
    [accessByClub],
  );

  return (
    <div className={`${transitionStyles.page} ${shared.stack} ${shared.stackWide}`}>
      <DashboardPageIntro
        eyebrow={eyebrow}
        heading="Mon compte"
        lead="Tes réglages valent pour tous tes clubs."
      />
      {/* En large : compte + clubs à gauche, notifications (longues) à droite. */}
      <div className={shared.columns}>
        <AccountSettingsSection />
        <div className={shared.tall}>
          <NotificationPreferencesSection
            showCoachSummary={isStaffSomewhere}
            showClubStandings={isAdminSomewhere}
          />
        </div>
        <MyClubsSection />
      </div>
      <AccountExitSection />
    </div>
  );
}
