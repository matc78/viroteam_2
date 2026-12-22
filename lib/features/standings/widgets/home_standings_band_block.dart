import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_motion.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/config/viro_standings.dart';
import 'package:viro_team_v2/config/viro_standings_band.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/services/standings/home_standings_summary.dart';

/// Bloc en biais de la bande de classement : « Seniors M1 3e ▲1 », ou
/// « Classement » si [summary] est `null`. Le passage d'un [tone] à l'autre
/// se fait en fondu ; [touchInset] agrandit la zone tactile autour du bloc.
class HomeStandingsBandBlock extends StatelessWidget {
  const HomeStandingsBandBlock({
    super.key,
    required this.summary,
    required this.tone,
    required this.touchInset,
    required this.onTap,
  });

  final HomeStandingsSummary? summary;
  final StandingsBandTone tone;
  final EdgeInsets touchInset;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelLarge?.copyWith(
      color: tone.foreground,
      fontSize: ViroStandings.bandLabelSize,
    );
    final rank = summary?.rank;
    final movement = summary?.movement ?? 0;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: touchInset,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              right: -ViroStandings.bandBlockOverlap,
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.skewX(-ViroStandings.bandSkew),
                child: AnimatedContainer(
                  duration: ViroMotion.standingsBandColorFade,
                  color: tone.background,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: ViroStandings.bandBlockPadding,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    summary?.label ?? AppCopy.standings.openStandings,
                    maxLines: 1,
                    style: style,
                  ),
                  if (rank != null) ...[
                    const SizedBox(width: ViroSpacing.xs),
                    Text(
                      AppCopy.standings.ordinal(rank),
                      style: style?.copyWith(
                        fontSize: ViroStandings.bandRankSize,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  if (movement != 0) ...[
                    const SizedBox(width: ViroSpacing.xs),
                    ViroIcon(
                      movement > 0
                          ? ViroIcons.arrowUpBold
                          : ViroIcons.arrowDownBold,
                      size: ViroStandings.bandMovementIcon,
                      color: tone.foreground,
                    ),
                    Text('${movement.abs()}', style: style),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
