import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_club_showcase.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/utils/locker_trophy_display.dart';
import 'package:viro_team_v2/features/club/utils/locker_view.dart';
import 'package:viro_team_v2/features/club/widgets/locker_avatar.dart';
import 'package:viro_team_v2/widgets/common/viro_rank_badge.dart';

/// Podium du trophée phare : les trois premières lignes classées sur des
/// marches or, argent, bronze (ordre d'affichage 2e, 1er, 3e), couronne
/// au-dessus du premier. Moins de trois classés : autant de marches.
class LockerPodium extends StatelessWidget {
  const LockerPodium({super.key, required this.trophy});

  final LockerTrophy trophy;

  @override
  Widget build(BuildContext context) {
    final top = trophy.rows.where((row) => row.rank != null).take(3).toList();
    if (top.isEmpty) return const SizedBox.shrink();
    // Le premier au centre, le deuxième à gauche, le troisième à droite.
    final ordered = [
      if (top.length > 1) top[1],
      top[0],
      if (top.length > 2) top[2],
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final (index, row) in ordered.indexed) ...[
          if (index > 0) const SizedBox(width: ViroSpacing.sm + 2),
          Expanded(
            child: LockerPodiumStep(
              row: row,
              isFirst: identical(row, top[0]),
              valueLabel: LockerTrophyDisplay.value(trophy.key, row.value),
            ),
          ),
        ],
      ],
    );
  }
}

/// Une marche du podium : avatar cerclé de la médaille, nom, valeur, puis
/// la marche teintée portant le rang (hauteur selon le rang).
class LockerPodiumStep extends StatelessWidget {
  const LockerPodiumStep({
    super.key,
    required this.row,
    required this.isFirst,
    required this.valueLabel,
  });

  final LockerRow row;

  /// Premier affiché (couronne, avatar plus grand).
  final bool isFirst;
  final String valueLabel;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final rank = (row.rank ?? 3).clamp(1, 3);
    final medal = rankBadgeColor(rank, palette.accent);
    final heights = ViroClubShowcase.podiumStepHeights;

    return Semantics(
      label: AppCopy.clubLocker.podiumSemantics(rank, row.name, valueLabel),
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isFirst)
            ViroIcon(
              ViroIcons.lockerCrown,
              size: ViroClubShowcase.podiumCrownSize,
              color: medal,
            ),
          LockerAvatar(
            name: row.name,
            photoUrl: row.photoUrl,
            isMe: row.isMe,
            size: isFirst
                ? ViroClubShowcase.podiumFirstAvatar
                : ViroClubShowcase.podiumAvatar,
            ringColor: medal,
            ringWidth: ViroClubShowcase.podiumRing,
          ),
          const SizedBox(height: ViroSpacing.sm),
          Text(
            row.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: row.isMe
                  ? palette.readableAccent(palette.accent)
                  : palette.textPrimary,
            ),
          ),
          Text(
            valueLabel,
            maxLines: 1,
            style: theme.bodySmall?.copyWith(color: palette.textSecondary),
          ),
          const SizedBox(height: ViroSpacing.sm),
          Container(
            width: double.infinity,
            height: heights[rank - 1],
            alignment: Alignment.topCenter,
            padding: const EdgeInsets.only(top: ViroSpacing.sm + 2),
            decoration: BoxDecoration(
              color: LockerTrophyDisplay.softBackground(medal, palette),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(ViroClubShowcase.podiumStepRadius),
                bottom: Radius.circular(ViroSpacing.xs + 2),
              ),
            ),
            child: Text(
              '$rank',
              style: theme.headlineSmall?.copyWith(
                fontSize: ViroClubShowcase.podiumNumberSize,
                fontWeight: FontWeight.w800,
                color: LockerTrophyDisplay.softForeground(medal, palette),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
