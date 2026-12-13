import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_colors.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/config/viro_standings.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/widgets/common/viro_card.dart';

/// Bilan à domicile (accent) ou à l'extérieur (orange).
class PoolTeamSeasonSideRecordTile extends StatelessWidget {
  const PoolTeamSeasonSideRecordTile({
    super.key,
    required this.isHome,
    required this.won,
    required this.lost,
    this.drawn,
  });

  final bool isHome;
  final int won;
  final int lost;

  /// Nuls (hand), `null` si les matchs nuls n'existent pas (volley).
  final int? drawn;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final copy = AppCopy.standings;
    final color = palette.readableAccent(
      isHome ? palette.accent : ViroColors.sportOrange,
    );
    return ViroCard(
      elevated: false,
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.symmetric(
        horizontal: ViroStandings.statTilePadding,
        vertical: ViroSpacing.sm,
      ),
      child: Row(
        children: [
          Container(
            width: ViroStandings.sideIconBox,
            height: ViroStandings.sideIconBox,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: palette.isDark ? 0.2 : 0.12),
              borderRadius: BorderRadius.circular(ViroSpacing.buttonRadius),
            ),
            child: ViroIcon(
              isHome ? ViroIcons.homeGame : ViroIcons.awayGame,
              size: ViroStandings.sideIcon,
              color: color,
            ),
          ),
          const SizedBox(width: ViroSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isHome ? copy.homeLabel : copy.awayLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.labelSmall?.copyWith(
                    color: palette.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  copy.sideRecord(won: won, lost: lost, drawn: drawn),
                  style: theme.bodyMedium?.copyWith(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
