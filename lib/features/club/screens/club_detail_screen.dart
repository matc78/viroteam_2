import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/config/viro_club_showcase.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/providers/club_audience_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_detail_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_home_matches_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_locker_providers.dart';
import 'package:viro_team_v2/features/club/widgets/club_audience_switcher.dart';
import 'package:viro_team_v2/features/club/widgets/club_compact_header.dart';
import 'package:viro_team_v2/features/club/widgets/club_detail_menu.dart';
import 'package:viro_team_v2/features/club/widgets/club_home_matches_carousel.dart';
import 'package:viro_team_v2/features/club/widgets/club_logo.dart';
import 'package:viro_team_v2/features/club/widgets/club_showcase_blocks.dart';
import 'package:viro_team_v2/features/fees/providers/fee_providers.dart';
import 'package:viro_team_v2/features/teams/providers/team_providers.dart';
import 'package:viro_team_v2/models/club.dart';
import 'package:viro_team_v2/providers/session_provider.dart';
import 'package:viro_team_v2/widgets/common/club_accent_theme.dart';
import 'package:viro_team_v2/widgets/common/viro_empty_error_state.dart';
import 'package:viro_team_v2/widgets/common/viro_entrance.dart';
import 'package:viro_team_v2/widgets/common/viro_logo_loader.dart';
import 'package:viro_team_v2/widgets/common/viro_refresh_indicator.dart';
import 'package:viro_team_v2/widgets/common/viro_scaffold.dart';

/// Fiche club, vitrine de ton équipe : en-tête compact (logo, nom une seule
/// fois), bande « Ton équipe » (rang, chiffres, prochain match), têtes
/// d'affiche du vestiaire, matchs à domicile, ta saison. Le vestiaire
/// complet et toutes les portes sont dans le menu en surimpression.
///
/// Au défilement, la barre se replie sur un fond opaque avec le petit logo
/// et le nom. Les blocs arrivent en cascade à la première ouverture
/// seulement. Un parent garde le sélecteur Moi / enfant sous l'en-tête.
class ClubDetailScreen extends ConsumerStatefulWidget {
  const ClubDetailScreen({super.key, required this.clubId});

  final String clubId;

  @override
  ConsumerState<ClubDetailScreen> createState() => _ClubDetailScreenState();
}

class _ClubDetailScreenState extends ConsumerState<ClubDetailScreen> {
  final _scroll = ScrollController();
  bool _collapsed = false;

  /// Vrai une fois la cascade d'arrivée lancée : elle ne rejoue plus.
  bool _entrancePlayed = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncSession());
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _syncSession() {
    ref.read(sessionProvider.notifier).setActiveClub(widget.clubId);
  }

  void _onScroll() {
    final collapsed = _scroll.offset > ViroClubShowcase.compactHeaderExtent;
    if (collapsed != _collapsed) setState(() => _collapsed = collapsed);
  }

  /// Fige la cascade après la première image avec données.
  void _markEntrancePlayed() {
    if (_entrancePlayed) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_entrancePlayed) setState(() => _entrancePlayed = true);
    });
  }

  /// Recharge la fiche club (bande, carrousel, vestiaire) sans bloquer
  /// indéfiniment sur les StreamProviders.
  Future<void> _refreshClub() async {
    final clubId = widget.clubId;
    ref.invalidate(clubHomeEventsProvider(clubId));
    ref.invalidate(teamLockerStatsProvider);
    ref.invalidate(teamLockerStaffStatsProvider);
    ref.invalidate(clubLockerStatsProvider(clubId));
    ref.invalidate(clubMemberProvider(clubId));
    ref.invalidate(myTeamsProvider(clubId));
    ref.invalidate(clubTeamsProvider(clubId));
    ref.invalidate(activeSeasonProvider(clubId));
    ref.invalidate(clubProvider(clubId));
    await ref.read(clubProvider(clubId).future);

    try {
      await Future.wait(<Future<Object?>>[
        ref.read(clubMemberProvider(clubId).future),
        ref.read(clubTeamsProvider(clubId).future),
      ]).timeout(const Duration(seconds: 8));
    } on TimeoutException {
      // L’indicateur se ferme quand même ; les streams peuvent rattraper ensuite.
    }
  }

  @override
  Widget build(BuildContext context) {
    final clubId = widget.clubId;
    final clubAsync = ref.watch(clubProvider(clubId));
    // Cible Moi | enfant pas encore connue : on attend plutôt que d'afficher
    // le vestiaire du compte connecté puis de basculer sur l'enfant.
    final audienceResolving = ref.watch(clubAudienceResolvingProvider(clubId));
    final memberAccent = ref.watch(clubMemberAccentProvider(clubId));
    final club = clubAsync.value;
    final menuClub = audienceResolving ? null : club;

    // Le menu est posé au-dessus du ViroScaffold entier : son voile flouté
    // couvre aussi l'app bar et la barre de statut.
    return ClubAccentTheme(
      accentColor: memberAccent,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ViroScaffold(
            fallbackRoute: AppRoutes.home,
            appBar: ViroAppBar(
              fallbackRoute: AppRoutes.home,
              collapsed: _collapsed,
              collapsedTitle: club == null ? null : _CollapsedTitle(club: club),
              onTitleTap: () => context.go(AppRoutes.home),
            ),
            body: clubAsync.when(
              loading: () => const Center(child: ViroLogoLoader()),
              error: (_, _) => ViroErrorState(
                onRetry: () => ref.invalidate(clubProvider(clubId)),
              ),
              data: (club) {
                if (club == null) {
                  return Center(child: Text(AppCopy.common.clubNotFound));
                }
                if (audienceResolving) {
                  return const Center(child: ViroLogoLoader());
                }
                _markEntrancePlayed();
                return _body(club);
              },
            ),
          ),
          if (menuClub != null) ClubDetailMenu(club: menuClub),
        ],
      ),
    );
  }

  Widget _body(Club club) {
    final clubId = club.id;
    final play = !_entrancePlayed;
    final hasHomeMatches =
        ref.watch(clubHomeMatchesProvider(clubId)).value?.isNotEmpty ?? false;
    Widget block(int order, Widget child) => SliverToBoxAdapter(
      child: ViroEntrance(order: order, play: play, child: child),
    );

    return ViroRefreshIndicator(
      onRefresh: _refreshClub,
      child: CustomScrollView(
        controller: _scroll,
        physics: ViroRefreshIndicator.scrollPhysics,
        slivers: [
          block(
            0,
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClubCompactHeader(
                  club: club,
                  seasonLabel: ref
                      .watch(activeSeasonProvider(clubId))
                      .value
                      ?.seasonLabel,
                ),
                ClubAudienceSwitcher(clubId: clubId),
                const SizedBox(height: ViroSpacing.sm),
              ],
            ),
          ),
          block(1, ClubTeamBandBlock(clubId: clubId)),
          block(
            2,
            // Bord à bord : le carrousel des stars gère ses marges.
            Padding(
              padding: const EdgeInsets.only(top: ViroSpacing.sm),
              child: ClubHeadlinersBlock(clubId: clubId),
            ),
          ),
          if (hasHomeMatches) ...[
            const SliverToBoxAdapter(child: ClubSectionRule()),
            block(3, ClubHomeMatchesCarousel(clubId: clubId)),
          ],
          block(4, ClubSeasonBlock(clubId: clubId)),
          // Marge basse : le bouton du menu ne masque rien.
          const SliverToBoxAdapter(
            child: SizedBox(
              height: ViroClubShowcase.menuButtonExtent + ViroSpacing.xl * 2,
            ),
          ),
        ],
      ),
    );
  }
}

/// Titre de la barre repliée : petit logo et nom du club.
class _CollapsedTitle extends StatelessWidget {
  const _CollapsedTitle({required this.club});

  final Club club;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      ClubLogo(club: club, size: ViroClubShowcase.collapsedLogoSize),
      const SizedBox(width: ViroSpacing.sm),
      Flexible(
        child: Text(club.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    ],
  );
}
