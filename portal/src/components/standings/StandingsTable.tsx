import { displayPoolTeamName } from "@/lib/standings/poolTeamSeason";
import {
  FEDERATION_PROVIDERS,
  type FederationProviderId,
  hasRankMovement,
  rankMovement,
  rankMovementHint,
  rankMovementLabel,
  type PoolStandingRow,
} from "@/lib/standings/standingsTypes";
import { YouChip } from "@/components/dashboard/YouChip";
import { Icon } from "@/components/ui/icons";
import { RankBadge } from "@/components/ui/RankBadge";
import styles from "./StandingsTable.module.css";

type StandingsTableProps = {
  rows: PoolStandingRow[];
  /** Fédération de la poule : colonnes Sets (volley) ou N et Buts (hand). */
  provider: FederationProviderId;
  /** Équipes du club suivies (lignes mises en avant). */
  highlightedKeys: Set<string>;
  /** Équipe dont la saison est ouverte (re-clic : la referme). */
  selectedKey: string | null;
  onSelectTeam: (teamKey: string) => void;
};

function signed(value: number): string {
  return value > 0 ? `+${value}` : String(value);
}

/**
 * Pastille pleine verte (places gagnées) ou rouge (places perdues) avec une
 * flèche blanche, ou trait gris discret (rang stable) depuis la semaine
 * précédente ; rien si le rang de référence est inconnu. Placée dans une
 * colonne à gauche du rang, hors de la ligne teintée (comme la pastille hors
 * tuile de l’app).
 */
function RankMovement({ movement }: { movement: number | null }) {
  if (movement == null) return null;
  const direction = movement > 0 ? "up" : movement < 0 ? "down" : "stable";
  const icon =
    direction === "up" ? "arrowUp" : direction === "down" ? "arrowDown" : "minus";
  return (
    <span
      className={styles.movement}
      data-direction={direction}
      title={rankMovementHint(movement)}
    >
      <Icon name={icon} size={direction === "stable" ? 15 : 14} />
      <span className="sr-only">{rankMovementLabel(movement)}</span>
    </span>
  );
}

/**
 * Tableau du classement d’une poule : médaille de rang (podium + 4e), équipes
 * suivies mises en avant ; un clic sur une équipe ouvre sa saison, un
 * second clic la referme.
 */
export function StandingsTable({
  rows,
  provider,
  highlightedKeys,
  selectedKey,
  onSelectTeam,
}: StandingsTableProps) {
  const { hasSets, allowsDraws, scoreLabel } = FEDERATION_PROVIDERS[provider];
  const diffTitle =
    hasSets || provider === "ffr"
      ? "Différence de points"
      : "Différence de buts";
  const showMovement = hasRankMovement(rows);
  return (
    <div className={styles.wrap}>
      <table className={styles.table}>
        <caption className="sr-only">
          Classement de la poule. Choisis une équipe pour voir sa saison.
        </caption>
        <thead>
          <tr>
            {showMovement ? (
              <th scope="col" className={styles.movementCol}>
                <span className="sr-only">Évolution de la semaine</span>
              </th>
            ) : null}
            <th scope="col" className={styles.rankCol}>
              <abbr title="Rang">#</abbr>
            </th>
            <th scope="col">Équipe</th>
            <th scope="col" className={styles.num}>
              <abbr title="Matchs joués">J</abbr>
            </th>
            <th scope="col" className={styles.num}>
              <abbr title="Victoires">V</abbr>
            </th>
            {allowsDraws ? (
              <th scope="col" className={styles.num}>
                <abbr title="Matchs nuls">N</abbr>
              </th>
            ) : null}
            <th scope="col" className={styles.num}>
              <abbr title="Défaites">D</abbr>
            </th>
            <th scope="col" className={`${styles.num} ${styles.wide}`}>
              {scoreLabel}
            </th>
            <th scope="col" className={`${styles.num} ${styles.wide}`}>
              <abbr title={diffTitle}>Diff.</abbr>
            </th>
            <th scope="col" className={`${styles.num} ${styles.points}`}>
              <abbr title="Points">Pts</abbr>
            </th>
          </tr>
        </thead>
        <tbody>
          {rows.map((row) => {
            const mine = highlightedKeys.has(row.key);
            const name = displayPoolTeamName(row.name);
            const opened = selectedKey === row.key;
            return (
              <tr
                key={row.key}
                className={styles.row}
                data-mine={mine ? "true" : undefined}
                data-selected={opened ? "true" : undefined}
              >
                {showMovement ? (
                  <td className={styles.movementCol}>
                    <RankMovement movement={rankMovement(row)} />
                  </td>
                ) : null}
                <td className={styles.rankCol}>
                  <RankBadge rank={row.rank} />
                </td>
                <td>
                  <button
                    type="button"
                    className={styles.teamButton}
                    aria-expanded={opened}
                    aria-label={`${name}, ${row.rank}e, ${row.points} points : ${opened ? "fermer" : "voir"} la saison`}
                    onClick={() => onSelectTeam(row.key)}
                  >
                    {name}
                    {mine ? (
                      <YouChip
                        label="nous"
                        title="Notre équipe"
                        className={styles.mineTag}
                      />
                    ) : null}
                  </button>
                </td>
                <td className={styles.num}>{row.played}</td>
                <td className={styles.num}>{row.won}</td>
                {allowsDraws ? (
                  <td className={styles.num}>{row.drawn}</td>
                ) : null}
                <td className={styles.num}>{row.lost}</td>
                <td className={`${styles.num} ${styles.wide}`}>
                  {hasSets
                    ? `${row.setsFor}-${row.setsAgainst}`
                    : `${row.scoreFor}-${row.scoreAgainst}`}
                </td>
                <td className={`${styles.num} ${styles.wide}`}>
                  {signed(
                    hasSets
                      ? row.pointsFor - row.pointsAgainst
                      : row.scoreFor - row.scoreAgainst,
                  )}
                </td>
                {/* Points en dernier, tout à droite. */}
                <td className={`${styles.num} ${styles.points}`}>
                  {row.points}
                </td>
              </tr>
            );
          })}
        </tbody>
      </table>
    </div>
  );
}
