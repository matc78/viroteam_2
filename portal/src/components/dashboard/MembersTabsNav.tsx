"use client";

import tabStyles from "@/components/dashboard/MembersTabs.module.css";

/** Onglet actif de la page Membres. */
export type MembersTab = "activation" | "roster" | "parents";

/** Barre d’onglets de la page Membres (Activation, Membres, Parents). */
export function MembersTabsNav({
  tab,
  canManageParents,
  onChange,
}: {
  tab: MembersTab;
  /** L’onglet Parents n’est visible que des gestionnaires de membres. */
  canManageParents: boolean;
  onChange: (tab: MembersTab) => void;
}) {
  return (
    <div className={tabStyles.tabs} role="tablist" aria-label="Membres">
      <button
        type="button"
        role="tab"
        aria-selected={tab === "activation"}
        className={`${tabStyles.tab} ${tab === "activation" ? tabStyles.tabActive : ""}`}
        onClick={() => onChange("activation")}
      >
        Activation
      </button>
      <button
        type="button"
        role="tab"
        aria-selected={tab === "roster"}
        className={`${tabStyles.tab} ${tab === "roster" ? tabStyles.tabActive : ""}`}
        onClick={() => onChange("roster")}
      >
        Membres
      </button>
      {canManageParents ? (
        <button
          type="button"
          role="tab"
          aria-selected={tab === "parents"}
          className={`${tabStyles.tab} ${tab === "parents" ? tabStyles.tabActive : ""}`}
          onClick={() => onChange("parents")}
        >
          Parents
        </button>
      ) : null}
    </div>
  );
}
