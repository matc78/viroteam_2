import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_colors.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_motion.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/config/viro_standings.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/models/team_federation.dart';
import 'package:viro_team_v2/services/standings/pool_team_season.dart';
import 'package:viro_team_v2/widgets/common/viro_card.dart';
import 'package:viro_team_v2/widgets/common/viro_rank_badge.dart';
import 'package:viro_team_v2/widgets/lists/team_standing_highlights.dart';

/// Largeur des colonnes chiffrées du classement (en-tête et lignes).
abstract final class StandingsColumns {
  static const double rank = 34;
  static const double stat = 34;
  static const double badge = 24;
}

/// Ligne du classement d'une poule : rang en médaille (or, argent, bronze,
/// chocolat, puis couleur du club) et fond opaque teinté de la médaille sur
/// les 4 premières places ; l'équipe du club est encadrée (bordure épaisse et
/// halo qui respire, [StandingMyTeamFrame]). [pointsGain] pose le satellite
/// « +n » des points pris cette semaine au-dessus des points. Avec
/// [showMovement], l'évolution de la semaine (pastille verte montante, rouge
/// descendante, trait si stable) s'affiche à gauche, hors de la tuile. Un tap
/// ouvre la saison de l'équipe. [entranceIndex] décale l'entrée en cascade
/// (aucune animation si `null`) ; [animateEntrance] à faux affiche la ligne
/// d'emblée, sans éclat de médaille (ligne reconstruite au défilement).
class TeamStandingListTile extends StatelessWidget {
  const TeamStandingListTile({
    super.key,
    required this.row,
    required this.isMyTeam,
    required this.accentColor,
    this.onTap,
    this.entranceIndex,
    this.animateEntrance = true,
    this.allowsDraws = false,
    this.showMovement = false,
    this.pointsGain,
  });

  final PoolStandingRow row;
  final bool isMyTeam;
  final Color accentColor;
  final VoidCallback? onTap;
  final int? entranceIndex;

  /// Joue l'entrée (cascade et éclat du podium). Faux une fois la première
  /// frame de la liste affichée.
  final bool animateEntrance;

  /// Affiche la colonne des nuls (hand) entre victoires et défaites.
  final bool allowsDraws;

  /// Réserve à gauche de la tuile la colonne d'évolution du rang (vrai dès
  /// qu'une équipe de la poule a un rang de référence, pour aligner toutes
  /// les lignes).
  final bool showMovement;

  /// Points pris (> 0) ou retirés (< 0) cette semaine, `null` sans satellite.
  final int? pointsGain;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final readable = palette.readableAccent(accentColor);
    final medalBackground = rankRowBackground(row.rank, palette);
    final medal = rankBadgeColor(row.rank, readable);
    final nameStyle = theme.bodyMedium?.copyWith(
      fontWeight: isMyTeam ? FontWeight.w800 : FontWeight.w600,
      color: isMyTeam ? readable : palette.textPrimary,
    );
    final statStyle = theme.bodyMedium?.copyWith(color: palette.textSecondary);

    Widget stat(String value, {bool strong = false}) => SizedBox(
      width: StandingsColumns.stat,
      child: Text(
        value,
        textAlign: TextAlign.end,
        style: strong
            ? statStyle?.copyWith(
                fontWeight: FontWeight.w800,
                color: palette.textPrimary,
              )
            : statStyle,
      ),
    );

    final card = ViroCard(
      onTap: onTap,
      margin: EdgeInsets.zero,
      accentColor: isMyTeam ? readable : null,
      borderColor: isMyTeam
          ? readable.withValues(alpha: 0.55)
          : medalBackground != null
          ? medal.withValues(alpha: palette.isDark ? 0.55 : 0.4)
          : null,
      backgroundColor: medalBackground,
      elevated: isMyTeam || medalBackground != null,
      semanticLabel: AppCopy.standings.standingSemantics(
        rank: row.rank,
        name: displayPoolTeamName(row.name),
        points: row.points,
        played: row.played,
        drawn: allowsDraws ? row.drawn : null,
        movement: row.rankMovement,
        pointsGain: pointsGain,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: ViroSpacing.sm,
        vertical: ViroSpacing.sm + 2,
      ),
      child: Row(
        children: [
          SizedBox(
            width: StandingsColumns.rank,
            child: Align(
              alignment: Alignment.centerLeft,
              child: row.rank > 0
                  ? ViroRankBadge(
                      rank: row.rank,
                      clubColor: readable,
                      size: StandingsColumns.badge,
                      shine: animateEntrance,
                    )
                  : const SizedBox.shrink(),
            ),
          ),
          Expanded(
            child: Text(
              displayPoolTeamName(row.name),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: nameStyle,
            ),
          ),
          stat('${row.played}'),
          stat('${row.won}'),
          if (allowsDraws) stat('${row.drawn}'),
          stat('${row.lost}'),
          // Points en dernier, tout à droite.
          stat('${row.points}', strong: true),
        ],
      ),
    );

    final framed = isMyTeam
        ? StandingMyTeamFrame(color: readable, child: card)
        : card;
    final gain = pointsGain;
    final decorated = gain == null
        ? framed
        : Stack(
            clipBehavior: Clip.none,
            children: [
              framed,
              Positioned(
                top: ViroStandings.pointsGainTop,
                right: ViroStandings.pointsGainRight,
                child: StandingPointsGainBadge(gain: gain),
              ),
            ],
          );

    final tile = Padding(
      // Marge de carte (md) + écart entre lignes (xs), hors cadre du halo.
      padding: const EdgeInsets.only(bottom: ViroSpacing.md + ViroSpacing.xs),
      child: showMovement
          ? Row(
              children: [
                SizedBox(
                  width: ViroStandings.movementGutter,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _RankMovementBadge(movement: row.rankMovement),
                  ),
                ),
                Expanded(child: decorated),
              ],
            )
          : decorated,
    );

    final index = entranceIndex;
    if (index == null ||
        (MediaQuery.maybeDisableAnimationsOf(context) ?? false)) {
      return tile;
    }
    return _StaggeredEntrance(index: index, play: animateEntrance, child: tile);
  }
}

/// Pastille pleine verte (places gagnées) ou rouge (places perdues) avec une
/// flèche blanche, ou trait gris discret (rang stable) depuis la semaine
/// précédente ; rien si le rang de référence est inconnu. Décorative :
/// l'évolution est lue dans le libellé de la ligne.
class _RankMovementBadge extends StatelessWidget {
  const _RankMovementBadge({required this.movement});

  final int? movement;

  @override
  Widget build(BuildContext context) {
    final moved = movement;
    if (moved == null) return const SizedBox.shrink();
    if (moved == 0) {
      return SizedBox.square(
        dimension: ViroStandings.movementBadge,
        child: Center(
          child: ViroIcon(
            ViroIcons.minusBold,
            size: ViroStandings.movementIcon,
            color: context.viroPalette.textMuted,
          ),
        ),
      );
    }
    final up = moved > 0;
    return Container(
      width: ViroStandings.movementBadge,
      height: ViroStandings.movementBadge,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: up ? ViroColors.success : ViroColors.error,
      ),
      alignment: Alignment.center,
      child: ViroIcon(
        up ? ViroIcons.arrowUpBold : ViroIcons.arrowDownBold,
        size: ViroStandings.movementIcon,
        color: ViroColors.white,
      ),
    );
  }
}

/// Entrée en cascade : fondu + léger glissement vers le haut, décalé selon
/// [index] (plafonné). Si [play] est faux, la ligne apparaît d'emblée ; une
/// animation déjà lancée va quand même à son terme (seul le début change).
class _StaggeredEntrance extends StatelessWidget {
  const _StaggeredEntrance({
    required this.index,
    required this.play,
    required this.child,
  });

  final int index;
  final bool play;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final step = index.clamp(0, ViroMotion.standingsRowStaggerMax);
    final delay = ViroMotion.standingsRowStagger * step;
    final total = delay + ViroMotion.standingsRowEnter;
    final start = delay.inMilliseconds / total.inMilliseconds;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: play ? 0 : 1, end: 1),
      duration: total,
      curve: Interval(start, 1, curve: ViroMotion.enter),
      child: child,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * ViroMotion.standingsRowOffset),
          child: child,
        ),
      ),
    );
  }
}
