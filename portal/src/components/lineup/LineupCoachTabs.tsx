import { Icon } from "@/components/ui/icons";
import { lineupCoachTabLabel, lineupCoachTabState } from "@/lib/lineup/lineupA11y";
import type { MatchLineupCoachTab } from "@/lib/lineup/matchLineupState";
import styles from "./LineupCoachTabs.module.css";

type LineupCoachTabsProps = {
  /** Onglets (mon onglet en premier), issus de `buildMatchLineupCoachTabs`. */
  tabs: MatchLineupCoachTab[];
  /** Coach dont l'onglet est affiché. */
  selectedCoachUid: string;
  /** `true` si ma compo a des changements non soumis (point orange). */
  myDraftDirty: boolean;
  /** Clic sur un onglet. */
  onSelect: (tab: MatchLineupCoachTab) => void;
};

/**
 * Onglets des coachs au-dessus du terrain (miroir de `LineupCoachTabs`) :
 * « Toi » puis les collègues, avec la marque d'état de leur proposition —
 * coche verte soumise, rond gris sinon, point orange si mon brouillon a des
 * changements non soumis. Rien n'est rendu sans onglet (un seul coach).
 */
export function LineupCoachTabs({ tabs, selectedCoachUid, myDraftDirty, onSelect }: LineupCoachTabsProps) {
  if (tabs.length === 0) return null;
  return (
    <div className={styles.tabs} role="tablist">
      {tabs.map((tab) => {
        const state = lineupCoachTabState(tab, myDraftDirty);
        const selected = tab.coachUid === selectedCoachUid;
        return (
          <button
            key={tab.coachUid}
            type="button"
            role="tab"
            className={styles.tab}
            aria-selected={selected}
            aria-label={lineupCoachTabLabel(tab, myDraftDirty)}
            onClick={() => onSelect(tab)}
          >
            <span className={styles.mark} data-mark={state} aria-hidden="true">
              {state === "submitted" ? <Icon name="check" size={12} /> : null}
            </span>
            {tab.label}
          </button>
        );
      })}
    </div>
  );
}
