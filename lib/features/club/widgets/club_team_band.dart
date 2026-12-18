import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_club_showcase.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_motion.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/utils/locker_trophy_display.dart';
import 'package:viro_team_v2/features/club/utils/team_showcase.dart';
import 'package:viro_team_v2/features/club/widgets/club_home_match_card.dart';
import 'package:viro_team_v2/features/club/widgets/club_rank_trend.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/utils/date_format_fr.dart';
import 'package:viro_team_v2/widgets/common/viro_count_up.dart';
import 'package:viro_team_v2/widgets/common/viro_pressable.dart';

/// Bande « Ton équipe » de la fiche club : fond doux de la couleur du club,
/// pleine largeur, une page par équipe ([count]) qui se fait glisser, points
/// dessous à partir de deux équipes.
class ClubTeamBand extends StatefulWidget {
  const ClubTeamBand({
    super.key,
    required this.count,
    required this.index,
    required this.onPageChanged,
    required this.pageBuilder,
    required this.toneColor,
  });

  /// Points de pagination (absents avec une seule équipe).
  static const dotsKey = ValueKey('club-team-band-dots');

  final int count;
  final int index;
  final ValueChanged<int> onPageChanged;
  final IndexedWidgetBuilder pageBuilder;

  /// Couleur du club (zone membre) : teinte le fond et les points.
  final Color toneColor;

  @override
  State<ClubTeamBand> createState() => _ClubTeamBandState();
}

class _ClubTeamBandState extends State<ClubTeamBand> {
  late final PageController _controller = PageController(
    initialPage: widget.index,
  );

  @override
  void didUpdateWidget(ClubTeamBand oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Index ramené dans les bornes par le provider (liste qui change).
    if (_controller.hasClients &&
        (_controller.page?.round() ?? widget.index) != widget.index) {
      _controller.jumpToPage(widget.index);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final pages = widget.count <= 1
        ? widget.pageBuilder(context, 0)
        : SizedBox(
            // Suit la taille de texte système, comme le carrousel des matchs.
            height: MediaQuery.textScalerOf(
              context,
            ).scale(ViroClubShowcase.bandPageHeight),
            child: PageView.builder(
              controller: _controller,
              itemCount: widget.count,
              onPageChanged: widget.onPageChanged,
              itemBuilder: widget.pageBuilder,
            ),
          );
    return ColoredBox(
      color: LockerTrophyDisplay.softBackground(widget.toneColor, palette),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: ViroSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            pages,
            if (widget.count > 1) ...[
              const SizedBox(height: ViroSpacing.sm),
              _Dots(
                key: ClubTeamBand.dotsKey,
                count: widget.count,
                active: widget.index,
                toneColor: widget.toneColor,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({
    super.key,
    required this.count,
    required this.active,
    required this.toneColor,
  });

  final int count;
  final int active;
  final Color toneColor;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    return Semantics(
      label: AppCopy.clubLocker.bandPageSemantics(active + 1, count),
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: ViroMotion.standard,
              curve: ViroMotion.enter,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == active
                  ? ViroClubShowcase.dotActiveWidth
                  : ViroClubShowcase.dotSize,
              height: ViroClubShowcase.dotSize,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(ViroClubShowcase.dotSize),
                color: i == active
                    ? LockerTrophyDisplay.softForeground(toneColor, palette)
                    : palette.textMuted,
              ),
            ),
        ],
      ),
    );
  }
}

/// Une page de la bande : nom de l'équipe et son rang, trois chiffres
/// centrés qui comptent jusqu'à leur valeur, puis le prochain match (rang
/// de l'adversaire compris). Un chiffre inconnu est masqué et les autres se
/// recentrent.
class ClubTeamBandPage extends StatelessWidget {
  const ClubTeamBandPage({
    super.key,
    required this.data,
    required this.onOpenMatch,
    required this.toneColor,
  });

  final TeamShowcaseData data;
  final ValueChanged<ClubEvent> onOpenMatch;

  /// Couleur du club : chiffres et filet, lisibles sur le fond teinté.
  final Color toneColor;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final copy = AppCopy.clubLocker;
    final rank = data.rank;
    final streak = data.winStreak;
    final presence = data.presencePercent;
    final ink = LockerTrophyDisplay.softForeground(toneColor, palette);
    final numberStyle = theme.headlineSmall?.copyWith(
      fontSize: ViroClubShowcase.bandStatSize,
      fontWeight: FontWeight.w800,
      color: ink,
      height: 1.05,
    );
    final stats = [
      if (streak != null) (streak, '', copy.bandWinStreak),
      if (presence != null) (presence, ' %', copy.bandPresence),
      (data.playerCount, '', copy.bandPlayers),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: ViroSpacing.screenHorizontal,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                  data.teamName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: palette.textPrimary,
                  ),
                ),
              ),
              if (rank != null) ...[
                const SizedBox(width: ViroSpacing.sm),
                ClubRankTrend(rank: rank.rank, movement: rank.movement),
              ],
            ],
          ),
          const SizedBox(height: ViroSpacing.sm + 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final (value, suffix, label) in stats)
                Column(
                  children: [
                    ViroCountUp(
                      value: value,
                      suffix: suffix,
                      style: numberStyle,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      style: theme.labelSmall?.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: ViroSpacing.sm + 2),
          Divider(
            height: ViroClubShowcase.sectionRule,
            thickness: ViroClubShowcase.sectionRule,
            color: ink.withValues(alpha: 0.15),
          ),
          _nextEventLine(context),
        ],
      ),
    );
  }

  /// Prochain match ; à défaut le prochain entraînement ; sinon une ligne
  /// « rien de prévu » (la bande garde sa forme).
  Widget _nextEventLine(BuildContext context) {
    final copy = AppCopy.clubLocker;
    if (data.nextMatch case final match?) {
      final opponentRank = match.opponentRank;
      return _NextEventLine(
        event: match.event,
        title: '${copy.versus} ${match.opponentName}',
        semantics: (when) =>
            copy.bandNextMatchSemantics(when, match.opponentName),
        trailing: opponentRank == null
            ? null
            : ClubRankTrend(
                rank: opponentRank.rank,
                movement: opponentRank.movement,
              ),
        onTap: () => onOpenMatch(match.event),
      );
    }
    if (data.nextTraining case final training?) {
      return _NextEventLine(
        event: training,
        title: copy.bandNextTraining,
        semantics: copy.bandNextTrainingSemantics,
        onTap: () => onOpenMatch(training),
      );
    }
    final palette = context.viroPalette;
    return Padding(
      padding: const EdgeInsets.only(top: ViroSpacing.sm),
      child: Text(
        copy.bandNothingPlanned,
        textAlign: TextAlign.center,
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: palette.textSecondary),
      ),
    );
  }
}

/// Ligne « prochain événement » de la bande : date au-dessus de l'heure,
/// [title] (adversaire ou « Prochain entraînement »), [trailing] éventuel
/// (rang adverse) et chevron ; ouvre l'événement.
class _NextEventLine extends StatelessWidget {
  const _NextEventLine({
    required this.event,
    required this.title,
    required this.semantics,
    required this.onTap,
    this.trailing,
  });

  final ClubEvent event;
  final String title;

  /// Libellé accessible, à partir de « jour · heure ».
  final String Function(String when) semantics;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final day = clubHomeMatchDayLabel(event.date);
    final time = formatEventTime(event.startTime);
    final when = time.isEmpty ? day : '$day · $time';
    final trailing = this.trailing;
    return ViroPressable(
      onTap: onTap,
      floating: false,
      label: semantics(when),
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.only(top: ViroSpacing.sm),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Date au-dessus de l'heure : laisse la place au titre.
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    day,
                    style: theme.bodySmall?.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                  if (time.isNotEmpty)
                    Text(
                      time,
                      style: theme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: palette.textPrimary,
                      ),
                    ),
                ],
              ),
              const SizedBox(width: ViroSpacing.sm + 4),
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                  ),
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: ViroSpacing.sm),
                trailing,
              ],
              const SizedBox(width: ViroSpacing.xs),
              ViroIcon(
                ViroIcons.chevronRight,
                size: ViroSpacing.md,
                color: palette.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
