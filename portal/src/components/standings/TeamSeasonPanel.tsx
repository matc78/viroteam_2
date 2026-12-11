"use client";

import { PoolMatchList } from "@/components/standings/PoolMatchList";
import { BackIconButton } from "@/components/ui/BackIconButton";
import { federationCopy } from "@/lib/copy/federationCopy";
import {
  displayPoolTeamName,
  hasPartialCalendar,
  type PoolTeamSeason,
} from "@/lib/standings/poolTeamSeason";
import {
  FEDERATION_PROVIDERS,
  type FederationProviderId,
} from "@/lib/standings/standingsTypes";
import { useDialogA11y } from "@/lib/ui/useDialogA11y";
import { RankBadge } from "@/components/ui/RankBadge";
import styles from "./TeamSeasonPanel.module.css";

type TeamSeasonPanelProps = {
  season: PoolTeamSeason;
  /** Fédération de la poule : sets et répartition 3-0 réservés au volley. */
  provider: FederationProviderId;
  /** Équipe du club (mise en avant). */
  isOwnTeam: boolean;
  onClose: () => void;
};

/**
 * Panneau latéral non modal : saison d’une équipe de la poule (rang, forme,
 * bilans, salles, parcours complet).
 */
export function TeamSeasonPanel({
  season,
  provider,
  isOwnTeam,
  onClose,
}: TeamSeasonPanelProps) {
  const panelRef = useDialogA11y({ onClose, modal: false });
  const row = season.row;
  const { hasSets, allowsDraws, hasBonusPoints, scoreLabel, hasFullPoolCalendar } =
    FEDERATION_PROVIDERS[provider];
  const name = displayPoolTeamName(season.name);
  const partialCalendar = hasPartialCalendar({
    isOwnTeam,
    hasFullPoolCalendar,
  });

  return (
    <div
      ref={panelRef}
      className={styles.panel}
      role="dialog"
      aria-modal="false"
      aria-labelledby="team-season-title"
    >
      <header className={styles.header}>
        <BackIconButton label="Fermer la saison" onClick={onClose} />
        <div className={styles.headerText}>
          <p className={styles.eyebrow}>
            {isOwnTeam ? "Ton équipe" : "Adversaire"}
          </p>
          <h2 id="team-season-title" className={styles.title}>
            {name}
          </h2>
        </div>
      </header>

      <div className={styles.body}>
        <div className={styles.hero}>
          <RankBadge rank={row ? row.rank : null} size="lg" />
          <div>
            <p className={styles.heroPoints}>
              {row ? `${row.points} pts` : "Pas encore classée"}
            </p>
            {row ? (
              <p className={styles.heroMeta}>
                {row.won} V ·{" "}
                {allowsDraws ? `${row.drawn} N · ` : ""}
                {row.lost} D · {row.played} joué
                {row.played > 1 ? "s" : ""}
              </p>
            ) : null}
          </div>
          {season.form.length > 0 ? (
            <ol className={styles.form} aria-label="Forme récente">
              {season.form.map((outcome, index) => (
                <li
                  key={index}
                  className={styles.formChip}
                  data-result={outcome}
                  data-last={
                    index === season.form.length - 1 ? "true" : undefined
                  }
                >
                  {federationCopy.outcomeLabel(outcome)}
                  {index === season.form.length - 1 ? (
                    <span className="sr-only"> (dernier match)</span>
                  ) : null}
                </li>
              ))}
            </ol>
          ) : null}
        </div>

        {row ? (
          <dl className={styles.stats}>
            {hasSets ? (
              <>
                <div>
                  <dt>Sets</dt>
                  <dd>
                    {row.setsFor}-{row.setsAgainst}
                  </dd>
                </div>
                <div>
                  <dt>Points</dt>
                  <dd>
                    {row.pointsFor}-{row.pointsAgainst}
                  </dd>
                </div>
              </>
            ) : (
              <>
                <div>
                  <dt>{scoreLabel}</dt>
                  <dd>
                    {row.scoreFor}-{row.scoreAgainst}
                  </dd>
                </div>
                {hasBonusPoints ? (
                  <div>
                    <dt>Bonus</dt>
                    <dd>
                      {federationCopy.bonusLine(
                        row.bonusOffensive,
                        row.bonusDefensive,
                      )}
                    </dd>
                  </div>
                ) : null}
              </>
            )}
            {partialCalendar ? null : (
              <>
                <div>
                  <dt>Domicile</dt>
                  <dd>
                    {season.homeWon} V ·{" "}
                    {allowsDraws ? `${season.homeDrawn} N · ` : ""}
                    {season.homeLost} D
                  </dd>
                </div>
                <div>
                  <dt>Extérieur</dt>
                  <dd>
                    {season.awayWon} V ·{" "}
                    {allowsDraws ? `${season.awayDrawn} N · ` : ""}
                    {season.awayLost} D
                  </dd>
                </div>
              </>
            )}
            {hasSets ? (
              <div className={styles.scoreline}>
                <dt>Scores</dt>
                <dd>
                  3-0 : {row.wins30} · 3-1 : {row.wins31} · 3-2 : {row.wins32} ·
                  2-3 : {row.losses23} · 1-3 : {row.losses13} · 0-3 :{" "}
                  {row.losses03}
                  {row.forfeits > 0 ? ` · forfaits : ${row.forfeits}` : ""}
                </dd>
              </div>
            ) : null}
          </dl>
        ) : null}

        {season.homeVenues.length > 0 ? (
          <p className={styles.venues}>
            <strong>Reçoit à :</strong> {season.homeVenues.join(" · ")}
          </p>
        ) : null}

        {/* Calendrier partiel : « aucun match à venir » serait trompeur. */}
        {partialCalendar && season.upcoming.length === 0 ? null : (
          <PoolMatchList
            title="À venir"
            matches={season.upcoming}
            emptyLabel="Plus de match à venir."
            showVenue
          />
        )}
        <PoolMatchList
          title={partialCalendar ? federationCopy.againstUsTitle : "Parcours"}
          matches={season.played}
          emptyLabel={
            partialCalendar
              ? federationCopy.againstUsEmpty
              : "Pas encore de match joué."
          }
        />
      </div>
    </div>
  );
}
