import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_club_showcase.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/widgets/locker_avatar.dart';
import 'package:viro_team_v2/widgets/common/viro_rank_badge.dart';

/// Ligne du classement complet d'un trophée : position (or, argent, bronze
/// sur le podium), avatar, nom et barre proportionnelle à la meilleure
/// valeur, valeur à droite. Ma ligne (ou celle de l'enfant suivi) est
/// teintée accent. Hors classement ([rank] `null`) : tiret et « Pas assez de
/// matchs » à la place de la barre et de la valeur.
class LockerRankingListTile extends StatelessWidget {
  const LockerRankingListTile({
    super.key,
    required this.rank,
    required this.name,
    required this.valueLabel,
    required this.barFraction,
    this.photoUrl,
    this.isMe = false,
  });

  /// Clé du fond teinté de ma ligne.
  static const meHighlightKey = ValueKey('locker-ranking-me');

  final int? rank;
  final String name;

  /// Valeur avec son unité (« 96 % »).
  final String valueLabel;

  /// Part de la barre, de 0 à 1.
  final double barFraction;
  final String? photoUrl;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final copy = AppCopy.clubLocker;
    final ranked = rank != null;
    final position = rank;
    final accent = palette.readableAccent(palette.accent);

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
              position == null ? copy.unrankedMark : '$position',
              textAlign: TextAlign.center,
              style: theme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: position != null && position <= 3
                    ? rankBadgeColor(position, palette.accent)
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.bodyLarge?.copyWith(
                    fontWeight: isMe ? FontWeight.w800 : FontWeight.w700,
                    color: isMe ? accent : palette.textPrimary,
                  ),
                ),
                const SizedBox(height: ViroSpacing.xs + 2),
                if (ranked)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(
                      ViroClubShowcase.rankingBarHeight / 2,
                    ),
                    child: LinearProgressIndicator(
                      value: barFraction,
                      minHeight: ViroClubShowcase.rankingBarHeight,
                      backgroundColor: palette.surfaceMuted,
                      color: isMe
                          ? accent
                          : palette.accent.withValues(alpha: 0.45),
                    ),
                  )
                else
                  Text(
                    copy.notEnoughGames,
                    style: theme.bodySmall?.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          if (ranked) ...[
            const SizedBox(width: ViroSpacing.sm + 4),
            Text(
              valueLabel,
              style: theme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: palette.textPrimary,
              ),
            ),
          ],
        ],
      ),
    );

    return Semantics(
      label: copy.rankingRowSemantics(rank, name, valueLabel),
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
