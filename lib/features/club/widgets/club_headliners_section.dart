import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_club_showcase.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/utils/locker_headliners.dart';
import 'package:viro_team_v2/features/club/utils/locker_view.dart';
import 'package:viro_team_v2/features/club/widgets/club_section_heading.dart';
import 'package:viro_team_v2/features/club/widgets/locker_headliner_avatar.dart';
import 'package:viro_team_v2/widgets/common/viro_swipe_switcher.dart';

/// « Les stars » de la fiche club : tous les trophées dans un carrousel qui
/// se fait glisser, bord à bord (podium d'abord, trophées piquants en
/// dernier), et « Tout voir › » vers le vestiaire ; aucune → pastille
/// trophée et seuil de séances à atteindre. Les marges de l'écran sont
/// gérées ici.
///
/// Le titre reste fixe ; quand [pageIndex] change (swipe de la bande
/// d'équipe), les avatars glissent dans le sens du swipe.
class ClubHeadlinersSection extends StatelessWidget {
  const ClubHeadlinersSection({
    super.key,
    required this.headliners,
    required this.play,
    required this.onOpen,
    required this.onSeeAll,
    this.pageIndex = 0,
    this.clubWide = false,
    this.teamTones = const {},
    this.emptyLabel,
  });

  final List<LockerHeadliner> headliners;

  /// Joue l'apparition des avatars (première ouverture de la fiche).
  final bool play;
  final ValueChanged<LockerHeadliner> onOpen;
  final VoidCallback onSeeAll;

  /// Périmètre Club (pas d'équipe) : « Les stars du club ».
  final bool clubWide;

  /// Page de la bande d'équipe affichée (sens de la transition).
  final int pageIndex;

  /// Ton de catégorie par id d'équipe (trophées d'équipe).
  final Map<String, Color> teamTones;

  /// Ligne d'attente quand [headliners] est vide (sinon le nombre minimal
  /// de séances pour être classé).
  final String? emptyLabel;

  @override
  Widget build(BuildContext context) {
    final copy = AppCopy.clubLocker;
    const inset = EdgeInsets.symmetric(
      horizontal: ViroSpacing.screenHorizontal,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: inset,
          child: ClubSectionHeading(
            title: clubWide ? copy.headlinersClubTitle : copy.headlinersTitle,
            actionLabel: copy.seeAll,
            actionSemantics: copy.headlinersSeeAllSemantics,
            onAction: onSeeAll,
          ),
        ),
        const SizedBox(height: ViroSpacing.xs),
        ViroSwipeSwitcher(
          index: pageIndex,
          child: headliners.isEmpty
              ? Padding(
                  padding: inset,
                  child: _HeadlinersEmpty(
                    label:
                        emptyLabel ??
                        copy.notEnoughSessions(lockerMinConvocations),
                  ),
                )
              : _carousel(),
        ),
      ],
    );
  }

  /// Tous les trophées, qui défilent bord à bord ; le premier s'aligne sur
  /// le titre.
  Widget _carousel() => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(
      horizontal: ViroSpacing.screenHorizontal,
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, headliner) in headliners.indexed) ...[
          if (index > 0) const SizedBox(width: ViroSpacing.sm),
          LockerHeadlinerAvatar(
            headliner: headliner,
            order: index,
            play: play,
            teamToneColor: headliner.isTeam
                ? teamTones[headliner.row.id]
                : null,
            onTap: () => onOpen(headliner),
          ),
        ],
      ],
    ),
  );
}

/// Aucune tête d'affiche : pastille trophée (taille d'un avatar) et texte.
class _HeadlinersEmpty extends StatelessWidget {
  const _HeadlinersEmpty({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: ViroSpacing.xs),
      child: Row(
        children: [
          Container(
            width: ViroClubShowcase.headlinerAvatar,
            height: ViroClubShowcase.headlinerAvatar,
            decoration: BoxDecoration(
              color: palette.surfaceMuted,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: ViroIcon(
              ViroIcons.trophyOutline,
              size: ViroClubShowcase.headlinerAvatar / 2,
              color: palette.textSecondary,
            ),
          ),
          const SizedBox(width: ViroSpacing.md),
          Expanded(
            child: Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: palette.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
