import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_colors.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/config/viro_standings.dart';
import 'package:viro_team_v2/copy/app_copy.dart';

/// Pastille de répartition des scores (« 3-0 ×1 ») : verte pour les
/// victoires, rouge pour les défaites, atténuée si aucun match.
class PoolTeamSeasonBreakdownChip extends StatelessWidget {
  const PoolTeamSeasonBreakdownChip({
    super.key,
    required this.label,
    required this.count,
    required this.win,
  });

  final String label;
  final int count;
  final bool win;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final active = count > 0;
    final color = !active
        ? palette.textMuted
        : win
        ? palette.successText
        : palette.errorText;
    final fill = !active
        ? palette.surfaceSubtle
        : (win ? ViroColors.success : ViroColors.error).withValues(
            alpha: palette.isDark ? 0.2 : 0.12,
          );
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: ViroSpacing.sm,
        vertical: ViroStandings.breakdownChipVerticalPadding,
      ),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(ViroSpacing.cardRadius),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$label ',
              style: TextStyle(color: color, fontWeight: FontWeight.w800),
            ),
            TextSpan(
              text: AppCopy.standings.breakdownCount(count),
              style: TextStyle(
                color: active ? palette.accent : palette.textMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        style: theme.labelSmall?.copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
