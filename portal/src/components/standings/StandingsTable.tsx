import { displayPoolTeamName } from "@/lib/standings/poolTeamSeason";
import {
  FEDERATION_PROVIDERS,
  type FederationProviderId,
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
 * Flèche verte (places gagnées), rouge (places perdues) ou trait gris (rang
 * stable) depuis la semaine précédente ; un emplacement vide garde
 * l’alignement si le rang de référence est inconnu.
 */
function RankMovement({ movement }: { movement: number | null }) {
  if (movement == null) {
    return <span className={styles.movement} aria-hidden="true" />;
  }
  const direction = movement > 0 ? "up" : movement < 0 ? "down" : "stable";
  const icon =
    direction === "up" ? "arrowUp" : direction === "down" ? "arrowDown" : "minus";
  return (
    <span
      className={styles.movement}
      data-direction={direction}
      title={rankMovementHint(movement)}
    >
      <Icon name={icon} size={14} />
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
  return (
    <div className={styles.wrap}>
      <table className={styles.table}>
        <caption className="sr-only">
          Classement de la poule. Choisis une équipe pour voir sa saison.
        </caption>
        <thead>
          <tr>
            <th scope="col" className={styles.rankCol}>
              <abbr title="Rang">#</abbr>
            </th>
            <th scope="col">Équipe</th>
            <th scope="col" className={`${styles.num} ${styles.points}`}>
              <abbr title="Points">Pts</abbr>
            </th>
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
                <td className={styles.rankCol}>
                  <span className={styles.rankCell}>
                    <RankBadge rank={row.rank} />
                    <RankMovement movement={rankMovement(row)} />
                  </span>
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
                <td className={`${styles.num} ${styles.points}`}>
                  {row.points}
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
              </tr>
            );
          })}
        </tbody>
      </table>
    </div>
  );
}
