import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_colors.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/config/viro_standings.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/widgets/common/viro_card.dart';

/// Stat « pour / contre » avec une jauge verte / rouge proportionnelle.
/// Le pour est en vert, le contre (D, sets ou points perdus) en rouge.
class PoolTeamSeasonRatioStatTile extends StatelessWidget {
  const PoolTeamSeasonRatioStatTile({
    super.key,
    required this.label,
    required this.forCount,
    required this.againstCount,
    this.drawCount,
    this.isRecord = false,
  });

  final String label;
  final int forCount;
  final int againstCount;

  /// Nuls (hand), `null` hors bilan de hand : segment et valeur neutres.
  final int? drawCount;

  /// `true` pour le bilan (`3V  1D`), sinon paire `9 - 7`.
  final bool isRecord;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final copy = AppCopy.standings;
    final draws = drawCount ?? 0;
    final total = forCount + againstCount + draws;
    final forColor = total == 0 ? palette.textPrimary : palette.successText;
    final againstColor = total == 0 ? palette.textPrimary : palette.errorText;
    final baseStyle = theme.titleSmall?.copyWith(
      fontWeight: FontWeight.w800,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final value = isRecord
        ? Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$forCount${copy.winShort}',
                  style: TextStyle(color: forColor),
                ),
                if (drawCount != null)
                  TextSpan(
                    text: '  $drawCount${copy.drawShort}',
                    style: TextStyle(color: palette.textSecondary),
                  ),
                TextSpan(
                  text: '  $againstCount${copy.lossShort}',
                  style: TextStyle(color: againstColor),
                ),
              ],
            ),
            maxLines: 1,
            style: baseStyle,
          )
        : Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$forCount',
                  style: TextStyle(color: forColor),
                ),
                TextSpan(
                  text: ' - ',
                  style: TextStyle(color: palette.textSecondary),
                ),
                TextSpan(
                  text: '$againstCount',
                  style: TextStyle(color: againstColor),
                ),
              ],
            ),
            maxLines: 1,
            style: baseStyle,
          );
    return ViroCard(
      elevated: false,
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.fromLTRB(
        ViroStandings.statTilePadding,
        ViroStandings.statTilePadding,
        ViroStandings.statTilePadding,
        ViroSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: theme.labelSmall?.copyWith(
              color: palette.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: ViroStandings.statLabelGap),
          FittedBox(fit: BoxFit.scaleDown, child: value),
          const SizedBox(height: ViroStandings.breakdownSpacing),
          ClipRRect(
            borderRadius: BorderRadius.circular(ViroSpacing.xs),
            child: SizedBox(
              height: ViroStandings.ratioBarHeight,
              child: total == 0
                  ? ColoredBox(color: palette.surfaceMuted)
                  : Row(
                      children: [
                        if (forCount > 0)
                          Expanded(
                            flex: forCount,
                            child: const ColoredBox(color: ViroColors.success),
                          ),
                        if (forCount > 0 && (draws > 0 || againstCount > 0))
                          const SizedBox(width: ViroStandings.ratioBarGap),
                        if (draws > 0)
                          Expanded(
                            flex: draws,
                            child: ColoredBox(color: palette.textSecondary),
                          ),
                        if (draws > 0 && againstCount > 0)
                          const SizedBox(width: ViroStandings.ratioBarGap),
                        if (againstCount > 0)
                          Expanded(
                            flex: againstCount,
                            child: const ColoredBox(color: ViroColors.error),
                          ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tuile compacte des bonus offensifs / défensifs (rugby).
class PoolTeamSeasonBonusStatTile extends StatelessWidget {
  const PoolTeamSeasonBonusStatTile({
    super.key,
    required this.label,
    required this.line,
  });

  final String label;
  final String line;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    return ViroCard(
      elevated: false,
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.fromLTRB(
        ViroStandings.statTilePadding,
        ViroStandings.statTilePadding,
        ViroStandings.statTilePadding,
        ViroSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: theme.labelSmall?.copyWith(
              color: palette.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: ViroStandings.statLabelGap),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              line,
              maxLines: 1,
              textAlign: TextAlign.center,
              style: theme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: palette.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
