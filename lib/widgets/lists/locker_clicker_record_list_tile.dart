import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_club_showcase.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/widgets/locker_avatar.dart';
import 'package:viro_team_v2/widgets/common/viro_rank_badge.dart';

/// Ligne des records du doigt d'or : rang (or, argent, bronze sur le
/// podium), avatar, nom et record en taps. Ma ligne (ou celle de l'enfant
/// suivi) est teintée accent ; un seul libellé accessible.
class LockerClickerRecordListTile extends StatelessWidget {
  const LockerClickerRecordListTile({
    super.key,
    required this.rank,
    required this.name,
    required this.best,
    this.photoUrl,
    this.isMe = false,
  });

  /// Clé du fond teinté de ma ligne.
  static const meHighlightKey = ValueKey('locker-clicker-record-me');

  final int rank;
  final String name;

  /// Record de la saison (taps en 10 s).
  final int best;
  final String? photoUrl;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final copy = AppCopy.clubLocker;
    final accent = palette.readableAccent(palette.accent);
    final value = copy.tapsValue(best);

    final row = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: ViroSpacing.sm + 4,
        vertical: ViroSpacing.sm + 2,
      ),
      child: Row(
        children: [
          SizedBox(
            width: ViroClubShowcase.rankingPositionWidth,
            child: Text(
              '$rank',
              textAlign: TextAlign.center,
              style: theme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: rank <= 3
                    ? rankBadgeColor(rank, palette.accent)
                    : palette.textMuted,
              ),
            ),
          ),
          const SizedBox(width: ViroSpacing.sm + 4),
          LockerAvatar(
            name: name,
            photoUrl: photoUrl,
            isMe: isMe,
            size: ViroClubShowcase.rankingAvatar,
          ),
          const SizedBox(width: ViroSpacing.sm + 4),
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.bodyLarge?.copyWith(
                fontWeight: isMe ? FontWeight.w800 : FontWeight.w700,
                color: isMe ? accent : palette.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: ViroSpacing.sm + 4),
          Text(
            value,
            style: theme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: palette.textPrimary,
            ),
          ),
        ],
      ),
    );

    return Semantics(
      label: copy.rankingRowSemantics(rank, name, value),
      excludeSemantics: true,
      child: isMe
          ? DecoratedBox(
              key: meHighlightKey,
              decoration: BoxDecoration(
                color: Color.lerp(
                  palette.surfaceCard,
                  palette.accent,
                  palette.isDark ? 0.22 : 0.1,
                ),
                borderRadius: BorderRadius.circular(
                  ViroClubShowcase.rankingRowRadius,
                ),
              ),
              child: row,
            )
          : row,
    );
  }
}
