import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/config/viro_club_showcase.dart';
import 'package:viro_team_v2/config/viro_motion.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/providers/club_audience_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_detail_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_home_matches_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_showcase_providers.dart';
import 'package:viro_team_v2/features/club/widgets/club_home_match_card.dart';
import 'package:viro_team_v2/features/club/widgets/club_section_card.dart';
import 'package:viro_team_v2/features/planning/utils/planning_event_display.dart';
import 'package:viro_team_v2/features/planning/widgets/planning_event_detail_sheet.dart';
import 'package:viro_team_v2/features/teams/providers/team_providers.dart';
import 'package:viro_team_v2/features/teams/utils/team_category_groups.dart';
import 'package:viro_team_v2/providers/service_providers.dart';

/// Carrousel « À domicile cette semaine » : une carte par match à domicile
/// des 7 prochains jours (toutes les équipes du club), swipable, avec un
/// indicateur de page sous les cartes (dès deux cartes ; compteur « 3/24 »
/// au-delà de [ViroClubShowcase.maxPageDots]). Masqué s'il n'y a
/// aucun match. Un tap ouvre la feuille de détail du match.
class ClubHomeMatchesCarousel extends ConsumerStatefulWidget {
  const ClubHomeMatchesCarousel({super.key, required this.clubId});

  final String clubId;

  @override
  ConsumerState<ClubHomeMatchesCarousel> createState() =>
      _ClubHomeMatchesCarouselState();
}

class _ClubHomeMatchesCarouselState
    extends ConsumerState<ClubHomeMatchesCarousel> {
  final _controller = PageController(
    viewportFraction: ViroClubShowcase.matchViewportFraction,
  );
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Ouvre le détail de [match] (même feuille que le planning du club).
  void _openMatch(ClubHomeMatch match) {
    ref
        .read(clubAnalyticsProvider)
        .trackHomeMatchTapped(
          role: ref.read(clubAnalyticsRoleProvider(widget.clubId)),
        );
    final team = match.team;
    PlanningEventDetailSheet.show(
      context: context,
      clubId: widget.clubId,
      event: match.event,
      teamLabel: team.name,
      excludeCoachUids: PlanningEventDisplay.coachUidsToExclude(
        match.event,
        {team.id: team},
      ),
      onCanceled: () {},
      rsvpAudience: RsvpAudience.selectedAudience,
    );
  }

  @override
  Widget build(BuildContext context) {
    final clubId = widget.clubId;
    final matches =
        ref.watch(clubHomeMatchesProvider(clubId)).value ?? const [];
    if (matches.isEmpty) return const SizedBox.shrink();

    // Carte de section, suivie de l'espace entre sections (rien si vide).
    return Padding(
      padding: const EdgeInsets.only(bottom: ViroSpacing.lg),
      child: ClubSectionCard(child: _content(context, matches)),
    );
  }

  /// Titre, carrousel et indicateur de page des [matches] (non vides).
  Widget _content(BuildContext context, List<ClubHomeMatch> matches) {
    final clubId = widget.clubId;
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final copy = AppCopy.clubLocker;
    final club = ref.watch(clubProvider(clubId)).value;
    final clubColor = ref.watch(clubMemberAccentProvider(clubId));
    final tones = ref.watch(teamCategoryTonesProvider(clubId));
    final page = _page.clamp(0, matches.length - 1);
    final cardHeight = MediaQuery.textScalerOf(
      context,
    ).scale(ViroClubShowcase.matchCardHeight);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            ViroSpacing.screenHorizontal,
            0,
            ViroSpacing.screenHorizontal,
            ViroSpacing.sm + 4,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  copy.homeMatchesTitle,
                  style: theme.titleLarge?.copyWith(
                    fontSize: ViroClubShowcase.sectionTitleSize,
                    fontWeight: FontWeight.w800,
                    color: palette.textPrimary,
                  ),
                ),
              ),
              Text(
                copy.homeMatchesCount(matches.length),
                style: theme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: palette.textSecondary,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: cardHeight,
          child: PageView.builder(
            controller: _controller,
            itemCount: matches.length,
            onPageChanged: (index) => setState(() => _page = index),
            itemBuilder: (_, index) => Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: ViroSpacing.xs + 2,
              ),
              child: ClubHomeMatchCard(
                match: matches[index],
                clubName: club?.name ?? '',
                clubLogoUrl: club?.logoUrl,
                clubColor: clubColor,
                toneColor: teamCategoryToneOf(tones, matches[index].team).color,
                onTap: () => _openMatch(matches[index]),
              ),
            ),
          ),
        ),
        if (matches.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: ViroSpacing.sm + 4),
            child: ExcludeSemantics(
              child: matches.length > ViroClubShowcase.maxPageDots
                  ? Text(
                      copy.homeMatchesPage(page + 1, matches.length),
                      textAlign: TextAlign.center,
                      style: theme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: palette.textSecondary,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var index = 0; index < matches.length; index++)
                          _PageDot(active: index == page),
                      ],
                    ),
            ),
          ),
      ],
    );
  }
}

/// Point de l'indicateur de page, étiré quand il est actif.
class _PageDot extends StatelessWidget {
  const _PageDot({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    return AnimatedContainer(
      duration: ViroMotion.standard,
      curve: ViroMotion.enter,
      margin: const EdgeInsets.symmetric(
        horizontal: ViroClubShowcase.dotSize / 2,
      ),
      width: active ? ViroClubShowcase.dotActiveWidth : ViroClubShowcase.dotSize,
      height: ViroClubShowcase.dotSize,
      decoration: BoxDecoration(
        color: active ? palette.accentFill : palette.borderStrong,
        borderRadius: BorderRadius.circular(ViroClubShowcase.dotSize / 2),
      ),
    );
  }
}
