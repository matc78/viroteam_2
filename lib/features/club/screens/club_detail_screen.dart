import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:viro_team_v2/config/project_config.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/config/viro_club_showcase.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/providers/club_audience_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_detail_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_home_matches_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_locker_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_showcase_providers.dart';
import 'package:viro_team_v2/features/club/widgets/club_audience_switcher.dart';
import 'package:viro_team_v2/features/club/widgets/club_detail_menu.dart';
import 'package:viro_team_v2/features/club/widgets/club_home_matches_carousel.dart';
import 'package:viro_team_v2/features/club/widgets/club_locker_section.dart';
import 'package:viro_team_v2/features/club/widgets/club_section_card.dart';
import 'package:viro_team_v2/features/club/widgets/club_showcase_header.dart';
import 'package:viro_team_v2/features/fees/providers/fee_providers.dart';
import 'package:viro_team_v2/features/teams/providers/team_providers.dart';
import 'package:viro_team_v2/providers/session_provider.dart';
import 'package:viro_team_v2/widgets/common/club_accent_theme.dart';
import 'package:viro_team_v2/widgets/common/viro_empty_error_state.dart';
import 'package:viro_team_v2/widgets/common/viro_logo_loader.dart';
import 'package:viro_team_v2/widgets/common/viro_refresh_indicator.dart';
import 'package:viro_team_v2/widgets/common/viro_scaffold.dart';

/// Fiche club, la page de la vie du club : en-tête centré (vitrine), matchs
/// à domicile de la semaine, vestiaire, et toutes les portes (planning,
/// équipes, gestion) dans le menu en surimpression, filtré par les droits.
///
/// Un parent garde le sélecteur Moi / enfant sous l'en-tête : le vestiaire
/// suit alors l'enfant, le menu reste celui du compte connecté.
class ClubDetailScreen extends ConsumerStatefulWidget {
  const ClubDetailScreen({super.key, required this.clubId});

  final String clubId;

  @override
  ConsumerState<ClubDetailScreen> createState() => _ClubDetailScreenState();
}

class _ClubDetailScreenState extends ConsumerState<ClubDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncSession());
  }

  void _syncSession() {
    ref.read(sessionProvider.notifier).setActiveClub(widget.clubId);
  }

  /// Recharge la fiche club (vitrine, carrousel, vestiaire) sans bloquer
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

    final menuClub = audienceResolving ? null : clubAsync.value;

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
              title: Text(clubAsync.value?.name ?? ProjectConfig.appName),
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

                return ViroRefreshIndicator(
                  onRefresh: _refreshClub,
                  child: CustomScrollView(
                    physics: ViroRefreshIndicator.scrollPhysics,
                    slivers: [
                      // Chaque section dans sa carte, espacées de lg ; le
                      // carrousel porte son espacement (absent s'il est vide).
                      const SliverToBoxAdapter(
                        child: SizedBox(height: ViroSpacing.md),
                      ),
                      SliverToBoxAdapter(
                        child: ClubSectionCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ClubShowcaseHeader(
                                club: club,
                                pills: ref.watch(
                                  clubShowcasePillsProvider(clubId),
                                ),
                                seasonLabel: ref
                                    .watch(activeSeasonProvider(clubId))
                                    .value
                                    ?.seasonLabel,
                              ),
                              ClubAudienceSwitcher(clubId: clubId),
                            ],
                          ),
                        ),
                      ),
                      const SliverToBoxAdapter(
                        child: SizedBox(height: ViroSpacing.lg),
                      ),
                      SliverToBoxAdapter(
                        child: ClubHomeMatchesCarousel(clubId: clubId),
                      ),
                      SliverToBoxAdapter(
                        child: ClubLockerSection(clubId: clubId),
                      ),
                      // Marge basse : le bouton du menu ne masque rien.
                      const SliverToBoxAdapter(
                        child: SizedBox(
                          height:
                              ViroClubShowcase.menuButtonExtent +
                              ViroSpacing.xl * 2,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          if (menuClub != null) ClubDetailMenu(club: menuClub),
        ],
      ),
    );
  }
}
