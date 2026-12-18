import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_club_showcase.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/providers/club_home_matches_providers.dart';
import 'package:viro_team_v2/features/club/utils/locker_trophy_display.dart';
import 'package:viro_team_v2/features/club/utils/name_initials.dart';
import 'package:viro_team_v2/utils/club_color.dart';
import 'package:viro_team_v2/utils/date_format_fr.dart';
import 'package:viro_team_v2/widgets/common/viro_pressable.dart';

/// Jour d'un match du carrousel (« Sam. 20 déc. »).
String clubHomeMatchDayLabel(DateTime date) {
  final weekday = formatWeekdayShort(date);
  final capitalized = weekday.isEmpty
      ? weekday
      : '${weekday[0].toUpperCase()}${weekday.substring(1)}';
  return '$capitalized ${date.day} ${formatMonthShort(date)}';
}

/// Carte d'un match à domicile : fond teinté de la catégorie de l'équipe,
/// compacte sur deux lignes : jour · lieu avec la puce de l'équipe à droite,
/// puis blason et nom du club et de l'adversaire de part et d'autre de
/// l'heure (rangs au classement s'ils sont connus). Un tap ouvre le détail.
class ClubHomeMatchCard extends StatelessWidget {
  const ClubHomeMatchCard({
    super.key,
    required this.match,
    required this.clubName,
    required this.clubColor,
    required this.toneColor,
    required this.onTap,
    this.clubLogoUrl,
  });

  /// Clé de la pastille de rang du club.
  static const clubRankKey = ValueKey('club-home-match-club-rank');

  /// Clé de la pastille de rang de l'adversaire.
  static const opponentRankKey = ValueKey('club-home-match-opponent-rank');

  final ClubHomeMatch match;
  final String clubName;
  final Color clubColor;

  /// Couleur de la catégorie de l'équipe (`TeamCategoryTone`).
  final Color toneColor;
  final VoidCallback onTap;
  final String? clubLogoUrl;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final copy = AppCopy.clubLocker;
    final event = match.event;
    final ink = LockerTrophyDisplay.softForeground(toneColor, palette);
    final day = clubHomeMatchDayLabel(event.date);
    final time = formatEventTime(event.startTime);
    final opponent = event.opponentName?.trim();
    final opponentName = opponent == null || opponent.isEmpty
        ? copy.opponentTbd
        : opponent;
    final venue = event.location?.trim();
    final radius = BorderRadius.circular(ViroClubShowcase.matchCardRadius);
    final labelStyle = theme.labelLarge?.copyWith(
      color: ink,
      fontWeight: FontWeight.w700,
    );

    return ViroPressable(
      onTap: onTap,
      floating: false,
      borderRadius: radius,
      label: copy.homeMatchSemantics(
        day: day,
        time: time,
        team: match.team.name,
        club: clubName,
        opponent: opponentName,
        venue: venue,
      ),
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: ViroSpacing.md,
            vertical: ViroClubShowcase.matchCardVerticalPadding,
          ),
          decoration: BoxDecoration(
            color: LockerTrophyDisplay.softBackground(toneColor, palette),
            borderRadius: radius,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  // Date, et le lieu en petit dessous : il garde toute la
                  // largeur au lieu d'être coupé après la date.
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(day, style: labelStyle),
                        if (venue != null && venue.isNotEmpty)
                          Text(
                            venue,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.bodySmall?.copyWith(color: ink),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: ViroSpacing.sm),
                  Flexible(
                    child: _Pill(
                      child: Text(
                        match.team.name,
                        maxLines: 2,
                        softWrap: true,
                        textAlign: TextAlign.center,
                        style: labelStyle,
                      ),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: _Side(
                      name: clubName,
                      crest: _Crest(
                        initials: nameInitials(clubName, maxLetters: 3),
                        background: clubColor,
                        foreground: inkOnBrandColor(clubColor),
                        logoUrl: clubLogoUrl,
                        ring: true,
                      ),
                      rank: match.clubRank,
                      movement: _movement(match),
                      rankKey: clubRankKey,
                      ink: ink,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: ViroSpacing.sm,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (time.isNotEmpty)
                          Text(
                            time,
                            style: theme.headlineSmall?.copyWith(
                              fontSize: ViroClubShowcase.matchTimeSize,
                              fontWeight: FontWeight.w800,
                              color: palette.textPrimary,
                            ),
                          ),
                        Text(copy.versus, style: labelStyle),
                      ],
                    ),
                  ),
                  Expanded(
                    child: _Side(
                      name: opponentName,
                      crest: _Crest(
                        initials: nameInitials(opponentName),
                        background: palette.surfaceCard,
                        foreground: palette.textSecondary,
                      ),
                      rank: match.opponentRank,
                      rankKey: opponentRankKey,
                      ink: ink,
                      mirrored: true,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Places gagnées (> 0) ou perdues (< 0) par le club, `null` si inconnu.
  static int? _movement(ClubHomeMatch match) {
    final rank = match.clubRank;
    final previous = match.clubPreviousRank;
    if (rank == null || previous == null || previous <= 0) return null;
    return previous - rank;
  }
}

/// Une équipe de la carte : blason à côté du nom et du rang éventuel ;
/// [mirrored] place le blason à droite (adversaire).
class _Side extends StatelessWidget {
  const _Side({
    required this.name,
    required this.crest,
    required this.rank,
    required this.rankKey,
    required this.ink,
    this.movement,
    this.mirrored = false,
  });

  final String name;
  final Widget crest;
  final int? rank;
  final Key rankKey;
  final Color ink;
  final int? movement;
  final bool mirrored;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final teamRank = rank;
    final moved = movement;
    final details = Flexible(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: mirrored
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Text(
            name,
            maxLines: 2,
            softWrap: true,
            textAlign: mirrored ? TextAlign.end : TextAlign.start,
            style: theme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: palette.textPrimary,
            ),
          ),
          if (teamRank != null) ...[
            const SizedBox(height: 2),
            // Se réduit plutôt que de déborder sur un nom de côté étroit.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: _Pill(
                key: rankKey,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      AppCopy.standings.ordinal(teamRank),
                      style: theme.labelMedium?.copyWith(
                        color: ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (moved != null && moved != 0) ...[
                      const SizedBox(width: 2),
                      ViroIcon(
                        moved > 0
                            ? ViroIcons.arrowUpBold
                            : ViroIcons.arrowDownBold,
                        size: ViroSpacing.sm + 4,
                        color: ink,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
    const gap = SizedBox(width: ViroSpacing.sm);
    return Row(
      mainAxisAlignment: mirrored
          ? MainAxisAlignment.end
          : MainAxisAlignment.start,
      children: mirrored ? [details, gap, crest] : [crest, gap, details],
    );
  }
}

/// Blason rond : logo, sinon initiales sur [background].
class _Crest extends StatelessWidget {
  const _Crest({
    required this.initials,
    required this.background,
    required this.foreground,
    this.logoUrl,
    this.ring = false,
  });

  final String initials;
  final Color background;
  final Color foreground;
  final String? logoUrl;
  final bool ring;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final logo = logoUrl?.trim();
    const size = ViroClubShowcase.matchCrestSize;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: background,
        border: ring
            ? Border.all(
                color: palette.surfaceCard,
                width: ViroClubShowcase.matchCrestRing,
              )
            : null,
        image: logo == null || logo.isEmpty
            ? null
            : DecorationImage(image: NetworkImage(logo), fit: BoxFit.cover),
      ),
      child: logo == null || logo.isEmpty
          ? Text(
              initials,
              style: TextStyle(
                color: foreground,
                fontWeight: FontWeight.w800,
                fontSize: size * 0.3,
              ),
            )
          : null,
    );
  }
}

/// Pastille blanche (surface) de la carte : équipe, rang.
class _Pill extends StatelessWidget {
  const _Pill({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: ViroSpacing.sm + 2,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: context.viroPalette.surfaceCard,
        borderRadius: BorderRadius.circular(ViroSpacing.md),
      ),
      child: child,
    );
  }
}
