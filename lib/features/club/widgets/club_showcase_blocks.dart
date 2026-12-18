import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/config/viro_club_showcase.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/providers/club_audience_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_detail_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_locker_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_team_showcase_providers.dart';
import 'package:viro_team_v2/features/club/utils/locker_headliners.dart';
import 'package:viro_team_v2/features/club/utils/locker_scopes.dart';
import 'package:viro_team_v2/features/club/utils/locker_trophy_tap.dart';
import 'package:viro_team_v2/features/club/widgets/club_headliners_section.dart';
import 'package:viro_team_v2/features/club/widgets/club_season_section.dart';
import 'package:viro_team_v2/features/club/widgets/club_team_band.dart';
import 'package:viro_team_v2/features/planning/utils/planning_event_display.dart';
import 'package:viro_team_v2/features/planning/widgets/planning_event_detail_sheet.dart';
import 'package:viro_team_v2/features/teams/providers/team_providers.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/widgets/common/section_shimmer.dart';
import 'package:viro_team_v2/widgets/common/viro_swipe_switcher.dart';

/// Ouvre le vestiaire du club [clubId], sur la puce [scope] si fournie.
void openClubLocker(BuildContext context, String clubId, LockerScope? scope) =>
    context.push(AppRoutes.clubLockerPath(clubId, scopeId: scope?.id));

/// Filet fin entre deux sections de la fiche club.
class ClubSectionRule extends StatelessWidget {
  const ClubSectionRule({super.key});

  @override
  Widget build(BuildContext context) => Divider(
    height: ViroSpacing.lg + ViroSpacing.sm,
    thickness: ViroClubShowcase.sectionRule,
    indent: ViroSpacing.screenHorizontal,
    endIndent: ViroSpacing.screenHorizontal,
    color: context.viroPalette.border,
  );
}

/// Bande « Ton équipe » : une page par équipe du compte (jouée puis
/// coachée) ; rien sans équipe.
class ClubTeamBandBlock extends ConsumerWidget {
  const ClubTeamBandBlock({super.key, required this.clubId});

  final String clubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scopes = ref.watch(showcaseScopesProvider(clubId));
    if (scopes.isEmpty) return const SizedBox.shrink();
    return ClubTeamBand(
      count: scopes.length,
      index: ref.watch(showcaseTeamIndexProvider(clubId)),
      onPageChanged: ref
          .read(showcaseTeamIndexProvider(clubId).notifier)
          .select,
      toneColor: ref.watch(clubMemberAccentProvider(clubId)),
      pageBuilder: (_, index) =>
          _TeamBandPage(clubId: clubId, teamId: scopes[index].teamId!),
    );
  }
}

class _TeamBandPage extends ConsumerWidget {
  const _TeamBandPage({required this.clubId, required this.teamId});

  final String clubId;
  final String teamId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showcase = ref.watch(
      teamShowcaseProvider((clubId: clubId, teamId: teamId)),
    );
    return showcase.when(
      skipLoadingOnReload: true,
      loading: () => const SectionShimmer(itemCount: 1),
      error: (_, _) => const SizedBox.shrink(),
      data: (data) => ClubTeamBandPage(
        data: data,
        onOpenMatch: (event) => _openMatch(context, ref, event),
        toneColor: ref.watch(clubMemberAccentProvider(clubId)),
      ),
    );
  }

  /// Ouvre le prochain match (même feuille que le planning du club).
  void _openMatch(BuildContext context, WidgetRef ref, ClubEvent event) {
    final team = (ref.read(clubTeamsProvider(clubId)).value ?? const [])
        .where((team) => team.id == teamId)
        .firstOrNull;
    PlanningEventDetailSheet.show(
      context: context,
      clubId: clubId,
      event: event,
      teamLabel: team?.name,
      excludeCoachUids: team == null
          ? const {}
          : PlanningEventDisplay.coachUidsToExclude(event, {team.id: team}),
      onCanceled: () {},
      rsvpAudience: RsvpAudience.selectedAudience,
    );
  }
}

/// « Les têtes d'affiche » du périmètre de la page ; squelette pendant le
/// chargement, ligne d'attente sans équipe. Les avatars rebondissent la
/// première fois qu'ils apparaissent (même si les stats arrivent après
/// l'ouverture), puis plus jamais pour ce passage sur la fiche.
class ClubHeadlinersBlock extends ConsumerStatefulWidget {
  const ClubHeadlinersBlock({super.key, required this.clubId});

  final String clubId;

  @override
  ConsumerState<ClubHeadlinersBlock> createState() =>
      _ClubHeadlinersBlockState();
}

class _ClubHeadlinersBlockState extends ConsumerState<ClubHeadlinersBlock> {
  /// Squelette aux marges de l'écran (la section, elle, va bord à bord).
  static const Widget _loading = Padding(
    padding: EdgeInsets.symmetric(horizontal: ViroSpacing.screenHorizontal),
    child: SectionShimmer(itemCount: 1),
  );

  bool _popped = false;

  /// Vrai pour le premier rendu avec des avatars, faux ensuite.
  bool _playOnce(bool hasHeadliners) {
    if (_popped || !hasHeadliners) return false;
    WidgetsBinding.instance.addPostFrameCallback((_) => _popped = true);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final clubId = widget.clubId;
    final scopesAsync = ref.watch(lockerScopesProvider(clubId));
    if (!scopesAsync.hasValue) {
      return scopesAsync.hasError ? const SizedBox.shrink() : _loading;
    }
    // Vestiaires de toutes les équipes de la bande gardés chargés : au swipe,
    // la nouvelle équipe glisse sans repasser par le squelette.
    final teamScopes = ref.watch(showcaseScopesProvider(clubId));
    for (final teamScope in teamScopes) {
      ref.watch(
        lockerViewForScopeProvider((clubId: clubId, scopeId: teamScope.id)),
      );
    }
    final scope = ref.watch(showcaseScopeProvider(clubId));
    if (scope == null) {
      return ClubHeadlinersSection(
        headliners: const [],
        clubWide: true,
        play: false,
        emptyLabel: AppCopy.clubLocker.emptyTitle,
        onOpen: (_) {},
        onSeeAll: () => openClubLocker(context, clubId, null),
      );
    }
    final viewAsync = ref.watch(
      lockerViewForScopeProvider((clubId: clubId, scopeId: scope.id)),
    );
    if (!viewAsync.hasValue) {
      return viewAsync.hasError ? const SizedBox.shrink() : _loading;
    }
    final view = viewAsync.requireValue;
    final headliners = selectHeadliners(view);
    return ClubHeadlinersSection(
      headliners: headliners,
      play: _playOnce(headliners.isNotEmpty),
      pageIndex: ref.watch(showcaseTeamIndexProvider(clubId)),
      clubWide: scope.kind == LockerScopeKind.club,
      teamTones: ref.watch(showcaseTeamTonesProvider(clubId)),
      onSeeAll: () => openClubLocker(context, clubId, scope),
      onOpen: (headliner) {
        final trophy = lockerTrophyOf(view, headliner.key);
        if (trophy == null) return;
        openLockerTrophy(
          context,
          ref,
          clubId: clubId,
          scope: scope,
          trophy: trophy,
        );
      },
    );
  }
}

/// « Ta saison » (ou celle de l'enfant suivi) : seulement si le périmètre
/// de la page a une carte perso. Précédée d'un filet.
class ClubSeasonBlock extends ConsumerWidget {
  const ClubSeasonBlock({super.key, required this.clubId});

  final String clubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Suit le swipe de la bande, comme les têtes d'affiche.
    return ViroSwipeSwitcher(
      index: ref.watch(showcaseTeamIndexProvider(clubId)),
      child: _content(context, ref) ?? const SizedBox.shrink(),
    );
  }

  /// Carte « Ta saison » du périmètre affiché ; `null` s'il n'en a pas.
  Widget? _content(BuildContext context, WidgetRef ref) {
    final scope = ref.watch(showcaseScopeProvider(clubId));
    if (scope == null || !scope.showsCard) return null;
    final card = ref
        .watch(lockerViewForScopeProvider((clubId: clubId, scopeId: scope.id)))
        .value
        ?.card;
    if (card == null) return null;
    final target = ref.watch(selectedClubAudienceProvider(clubId));
    final copy = AppCopy.clubLocker;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ClubSectionRule(),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: ViroSpacing.screenHorizontal,
          ),
          child: ClubSeasonSection(
            title: target != null && target.isChild
                ? copy.childCardTitle(target.label)
                : copy.seasonTitle,
            presencePercent: card.presencePercent,
            presenceRank: card.rank,
            streak: card.streak,
            bestStreak: card.bestStreak,
            onOpenDetail: () => openClubLocker(context, clubId, scope),
          ),
        ),
      ],
    );
  }
}
