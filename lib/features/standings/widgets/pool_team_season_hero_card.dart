import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_colors.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/config/viro_standings.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/models/team_federation.dart';
import 'package:viro_team_v2/services/standings/pool_team_season.dart';
import 'package:viro_team_v2/widgets/common/viro_card.dart';
import 'package:viro_team_v2/widgets/common/viro_rank_badge.dart';

/// Carte héro : médaille de rang, points, matchs joués et forme récente,
/// sur un fond teinté de la médaille (ou de la couleur du club).
class PoolTeamSeasonHeroCard extends StatelessWidget {
  const PoolTeamSeasonHeroCard({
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
    final rank = row?.rank ?? 0;
    final tint = rank > 0 ? rankBadgeColor(rank, accent) : accent;
    final background = Color.alphaBlend(
      tint.withValues(alpha: palette.isDark ? 0.2 : 0.1),
      palette.surfaceCard,
    );

    return ViroCard(
      margin: EdgeInsets.zero,
      accentColor: tint,
      backgroundColor: background,
      borderColor: tint.withValues(alpha: palette.isDark ? 0.5 : 0.35),
      padding: const EdgeInsets.all(ViroSpacing.md),
      child: Row(
        children: [
          if (rank > 0) ...[
            ViroRankBadge(
              rank: rank,
              clubColor: accent,
              size: ViroStandings.heroBadge,
            ),
            const SizedBox(width: ViroSpacing.md),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (row != null) ...[
                  // Le rang est porté par le ViroRankBadge : pas d'ordinal
                  // « 1er » répété à côté.
                  Text(
                    '${row.points} ${copy.pointsUnit}',
                    style: theme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: palette.readableAccent(accent),
                    ),
                  ),
                  Text(
                    copy.playedCount(row.played),
                    style: theme.bodySmall?.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                ],
                if (season.form.isNotEmpty) ...[
                  const SizedBox(height: ViroSpacing.sm),
                  Row(
                    children: [
                      Text(
                        copy.form,
                        style: theme.labelSmall?.copyWith(
                          color: palette.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: ViroSpacing.sm),
                      for (final (index, outcome) in season.form.indexed)
                        PoolTeamSeasonFormChip(
                          outcome: outcome,
                          isLast: index == season.form.length - 1,
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Pastille V / N / D de la forme récente (nul : gris neutre, sans halo).
/// [isLast] entoure la pastille d'un anneau de sa couleur : dernier match.
class PoolTeamSeasonFormChip extends StatelessWidget {
  const PoolTeamSeasonFormChip({
    super.key,
    required this.outcome,
    this.isLast = false,
  });

  final MatchOutcome outcome;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final copy = AppCopy.standings;
    final isDraw = outcome == MatchOutcome.draw;
    final color = switch (outcome) {
      MatchOutcome.win => ViroColors.success,
      MatchOutcome.draw => palette.surfaceMuted,
      MatchOutcome.loss => ViroColors.error,
    };
    final label = switch (outcome) {
      MatchOutcome.win => copy.winShort,
      MatchOutcome.draw => copy.drawShort,
      MatchOutcome.loss => copy.lossShort,
    };
    final chip = Container(
      width: ViroStandings.formChip,
      height: ViroStandings.formChip,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: isDraw
            ? null
            : [
                BoxShadow(
                  color: color.withValues(alpha: 0.35),
                  blurRadius: ViroStandings.formChipShadowBlur,
                  offset: const Offset(0, ViroStandings.formChipShadowOffsetY),
                ),
              ],
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: isDraw ? palette.textSecondary : ViroColors.white,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(right: ViroSpacing.xs),
      child: isLast
          ? Semantics(
              hint: copy.lastMatchHint,
              child: Container(
                padding: const EdgeInsets.all(ViroStandings.formLastRingGap),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isDraw ? palette.textSecondary : color,
                    width: ViroStandings.formLastRingWidth,
                  ),
                ),
                child: chip,
              ),
            )
          : chip,
    );
  }
}
