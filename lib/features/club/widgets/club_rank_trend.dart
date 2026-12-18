import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_motion.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';

/// Pastille de classement « 3e ▲1 » : rang, puis flèche à l'accent du club
/// (places gagnées) ou grise (places perdues) et leur nombre ; rien si stable ou
/// inconnu. La flèche monte ou descend une fois à l'apparition.
class ClubRankTrend extends StatelessWidget {
  const ClubRankTrend({super.key, required this.rank, this.movement});

  final int rank;

  /// Places gagnées (> 0) ou perdues (< 0) ; `null` si inconnu.
  final int? movement;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final moved = movement ?? 0;
    // Couleurs de l'app (accent du club / texte secondaire) plutôt que vert
    // et rouge : la fiche garde une seule teinte dominante.
    final trendColor = moved > 0
        ? palette.readableAccent(palette.accent)
        : palette.textSecondary;
    final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final direction = moved > 0 ? 1.0 : -1.0;

    return Semantics(
      label: AppCopy.clubLocker.rankTrendSemantics(rank, moved),
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: ViroSpacing.sm - 1,
          vertical: 2,
        ),
        decoration: BoxDecoration(
          color: palette.surfaceCard,
          borderRadius: BorderRadius.circular(ViroSpacing.md),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              AppCopy.standings.ordinal(rank),
              style: theme.labelMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: palette.textPrimary,
              ),
            ),
            if (moved != 0) ...[
              const SizedBox(width: 3),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: reduced ? Duration.zero : ViroMotion.rankArrowNudge,
                curve: ViroMotion.emphasis,
                builder: (context, t, child) => Opacity(
                  opacity: t.clamp(0, 1),
                  child: Transform.translate(
                    offset: Offset(
                      0,
                      direction * ViroMotion.rankArrowOffset * (1 - t),
                    ),
                    child: child,
                  ),
                ),
                child: ViroIcon(
                  moved > 0 ? ViroIcons.arrowUpBold : ViroIcons.arrowDownBold,
                  size: ViroSpacing.sm + 4,
                  color: trendColor,
                ),
              ),
              Text(
                '${moved.abs()}',
                style: theme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: trendColor,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
