import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/config/viro_club_showcase.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/widgets/club_logo.dart';
import 'package:viro_team_v2/features/teams/providers/team_providers.dart';
import 'package:viro_team_v2/models/club.dart';

/// En-tête compact de la fiche club : logo à gauche, nom du club (seule
/// occurrence de la page) et ligne « Saison · membres · équipes ». Sur le
/// fond de `ViroScaffold`, sans carte ni bandeau.
class ClubCompactHeader extends ConsumerWidget {
  const ClubCompactHeader({super.key, required this.club, this.seasonLabel});

  final Club club;

  /// Saison active (« 2026-2027 ») ; absente → pas de mention de saison.
  final String? seasonLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final copy = AppCopy.clubLocker;
    final teams = ref.watch(clubTeamsProvider(club.id)).value;
    final season = seasonLabel;
    final meta = [
      if (season != null && season.isNotEmpty) copy.seasonLabel(season),
      AppCopy.club.membersCount(club.memberCount),
      if (teams != null) copy.teamsCount(teams.length),
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: ViroSpacing.screenHorizontal,
        vertical: ViroSpacing.sm,
      ),
      child: Row(
        children: [
          ClubLogo(club: club, size: ViroClubShowcase.compactLogoSize),
          const SizedBox(width: ViroSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    club.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.headlineSmall?.copyWith(
                      fontSize: ViroClubShowcase.compactClubNameSize,
                      fontWeight: FontWeight.w800,
                      color: palette.textPrimary,
                      height: 1.15,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.bodySmall?.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
