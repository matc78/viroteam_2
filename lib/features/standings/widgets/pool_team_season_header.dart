import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/config/viro_standings.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/standings/widgets/pool_team_season_breakdown_chip.dart';
import 'package:viro_team_v2/features/standings/widgets/pool_team_season_hero_card.dart';
import 'package:viro_team_v2/features/standings/widgets/pool_team_season_side_record_tile.dart';
import 'package:viro_team_v2/features/standings/widgets/pool_team_season_stat_tiles.dart';
import 'package:viro_team_v2/features/standings/widgets/standings_section_title.dart';
import 'package:viro_team_v2/services/standings/pool_team_season.dart';
import 'package:viro_team_v2/widgets/common/viro_card.dart';

/// En-tête de la saison d'une équipe : carte héro (médaille de rang,
/// points, forme), stats avec jauges pour / contre, répartition des scores
/// en pastilles (volley), buts et nuls (hand), bilan domicile / extérieur et
/// salles.
class PoolTeamSeasonHeader extends StatelessWidget {
  const PoolTeamSeasonHeader({
    super.key,
    required this.season,
    required this.accent,
  });

  final PoolTeamSeason season;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final copy = AppCopy.standings;
    final row = season.row;
    final hasSets = season.provider.hasSets;
    final allowsDraws = season.provider.allowsDraws;
    final hasBonusPoints = season.provider.hasBonusPoints;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (row != null || season.form.isNotEmpty)
          PoolTeamSeasonHeroCard(season: season, accent: accent),
        if (row != null) ...[
          const SizedBox(height: ViroSpacing.sm),
          Row(
            children: [
              Expanded(
                child: PoolTeamSeasonRatioStatTile(
                  label: copy.statRecord,
                  forCount: row.won,
                  againstCount: row.lost,
                  drawCount: allowsDraws ? row.drawn : null,
                  isRecord: true,
                ),
              ),
              const SizedBox(width: ViroSpacing.sm),
              if (hasSets) ...[
                Expanded(
                  child: PoolTeamSeasonRatioStatTile(
                    label: copy.statSets,
                    forCount: row.setsFor,
                    againstCount: row.setsAgainst,
                  ),
                ),
                const SizedBox(width: ViroSpacing.sm),
                Expanded(
                  child: PoolTeamSeasonRatioStatTile(
                    label: copy.statPoints,
                    forCount: row.pointsFor,
                    againstCount: row.pointsAgainst,
                  ),
                ),
              ] else ...[
                Expanded(
                  flex: hasBonusPoints ? 1 : 2,
                  child: PoolTeamSeasonRatioStatTile(
                    label: copy.statScore(season.provider),
                    forCount: row.scoreFor,
                    againstCount: row.scoreAgainst,
                  ),
                ),
                if (hasBonusPoints) ...[
                  const SizedBox(width: ViroSpacing.sm),
                  Expanded(
                    child: PoolTeamSeasonBonusStatTile(
                      label: copy.statBonus,
                      line: copy.bonusLine(
                        row.bonusOffensive,
                        row.bonusDefensive,
                      ),
                    ),
                  ),
                ],
              ],
            ],
          ),
          if (hasSets) ...[
            const SizedBox(height: ViroSpacing.sm),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: ViroStandings.breakdownSpacing,
              runSpacing: ViroStandings.breakdownSpacing,
              children: [
                PoolTeamSeasonBreakdownChip(
                  label: '3-0',
                  count: row.wins30,
                  win: true,
                ),
                PoolTeamSeasonBreakdownChip(
                  label: '3-1',
                  count: row.wins31,
                  win: true,
                ),
                PoolTeamSeasonBreakdownChip(
                  label: '3-2',
                  count: row.wins32,
                  win: true,
                ),
                PoolTeamSeasonBreakdownChip(
                  label: '2-3',
                  count: row.losses23,
                  win: false,
                ),
                PoolTeamSeasonBreakdownChip(
                  label: '1-3',
                  count: row.losses13,
                  win: false,
                ),
                PoolTeamSeasonBreakdownChip(
                  label: '0-3',
                  count: row.losses03,
                  win: false,
                ),
              ],
            ),
          ],
        ],
        // Calendrier partiel (adversaire hors poule complète) : bilans trompeurs.
        if (season.played.isNotEmpty && !season.hasPartialCalendar) ...[
          const SizedBox(height: ViroSpacing.sm),
          Row(
            children: [
              Expanded(
                child: PoolTeamSeasonSideRecordTile(
                  isHome: true,
                  won: season.homeWon,
                  lost: season.homeLost,
                  drawn: allowsDraws ? season.homeDrawn : null,
                ),
              ),
              const SizedBox(width: ViroSpacing.sm),
              Expanded(
                child: PoolTeamSeasonSideRecordTile(
                  isHome: false,
                  won: season.awayWon,
                  lost: season.awayLost,
                  drawn: allowsDraws ? season.awayDrawn : null,
                ),
              ),
            ],
          ),
        ],
        if (season.provider.providesVenues) ...[
          StandingsSectionTitle(label: copy.venuesTitle),
          if (season.homeVenues.isEmpty)
            StandingsSectionHint(label: copy.venuesEmpty)
          else
            ViroCard(
              elevated: false,
              margin: EdgeInsets.zero,
              padding: const EdgeInsets.symmetric(
                horizontal: ViroSpacing.md,
                vertical: ViroStandings.statTilePadding,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, venue) in season.homeVenues.indexed)
                    Padding(
                      padding: EdgeInsets.only(
                        top: index == 0 ? 0 : ViroSpacing.sm,
                      ),
                      child: Row(
                        children: [
                          ViroIcon(
                            ViroIcons.place,
                            size: ViroStandings.venueIcon,
                            color: palette.readableAccent(accent),
                          ),
                          const SizedBox(width: ViroSpacing.sm),
                          Expanded(
                            child: Text(
                              displayPoolTeamName(venue),
                              style: theme.bodyMedium?.copyWith(
                                color: palette.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}
