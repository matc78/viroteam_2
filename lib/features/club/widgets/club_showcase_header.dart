import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/config/viro_club_showcase.dart';
import 'package:viro_team_v2/config/viro_motion.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/providers/club_detail_providers.dart';
import 'package:viro_team_v2/features/club/utils/name_initials.dart';
import 'package:viro_team_v2/features/club/widgets/club_context_avatar.dart';
import 'package:viro_team_v2/features/teams/providers/team_providers.dart';
import 'package:viro_team_v2/models/club.dart';
import 'package:viro_team_v2/utils/club_color.dart';
import 'package:viro_team_v2/widgets/common/viro_role_badge.dart';

/// Une casquette du compte dans le club : rôle et, pour Joueur / Coach,
/// l'équipe concernée (« Joueur · Seniors M »).
class ClubShowcaseRolePill {
  const ClubShowcaseRolePill({required this.role, this.teamName});

  final ViroRole role;
  final String? teamName;
}

/// En-tête centré de la fiche club : logo (photo, sinon initiales sur la
/// couleur du club), nom, ligne « Saison · membres · équipes », puis une
/// pastille par casquette, centrées et qui passent à la ligne. Fond laissé
/// à `ViroScaffold` (formes décoratives), jamais de bandeau plein.
class ClubShowcaseHeader extends ConsumerWidget {
  const ClubShowcaseHeader({
    super.key,
    required this.club,
    required this.pills,
    this.seasonLabel,
  });

  final Club club;
  final List<ClubShowcaseRolePill> pills;

  /// Saison active (« 2026-2027 ») ; absente → pas de mention de saison.
  final String? seasonLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final copy = AppCopy.clubLocker;
    final accent = ref.watch(clubMemberAccentProvider(club.id));
    final teams = ref.watch(clubTeamsProvider(club.id)).value;
    final season = seasonLabel;
    final meta = [
      if (season != null && season.isNotEmpty) copy.seasonLabel(season),
      AppCopy.club.membersCount(club.memberCount),
      if (teams != null) copy.teamsCount(teams.length),
    ].join(' · ');
    final logoUrl = club.logoUrl?.trim();
    const logoSize = ViroClubShowcase.logoSize;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        ViroSpacing.screenHorizontal,
        ViroSpacing.md,
        ViroSpacing.screenHorizontal,
        0,
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(ViroClubShowcase.logoRing),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: palette.surfaceCard,
              boxShadow: ViroMotion.cardShadow(palette),
            ),
            child: logoUrl != null && logoUrl.isNotEmpty
                ? ClubContextAvatar(
                    club: club,
                    accentColor: accent,
                    size: logoSize,
                    borderRadius: logoSize / 2,
                  )
                : Container(
                    width: logoSize,
                    height: logoSize,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: accent,
                    ),
                    child: ExcludeSemantics(
                      child: Text(
                        nameInitials(club.name, maxLetters: 3),
                        style: theme.headlineMedium?.copyWith(
                          color: inkOnBrandColor(accent),
                          fontWeight: FontWeight.w800,
                          fontSize: logoSize * 0.31,
                        ),
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: ViroSpacing.md + 2),
          Semantics(
            header: true,
            child: Text(
              club.name,
              textAlign: TextAlign.center,
              style: theme.headlineSmall?.copyWith(
                fontSize: ViroClubShowcase.clubNameSize,
                fontWeight: FontWeight.w800,
                color: palette.textPrimary,
                height: 1.15,
              ),
            ),
          ),
          const SizedBox(height: ViroSpacing.xs),
          Text(
            meta,
            textAlign: TextAlign.center,
            style: theme.bodyMedium?.copyWith(color: palette.textSecondary),
          ),
          if (pills.isNotEmpty) ...[
            const SizedBox(height: ViroSpacing.md),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: ViroSpacing.sm,
              runSpacing: ViroSpacing.sm,
              children: [
                for (final pill in pills)
                  ViroRoleBadge(role: pill.role, detail: pill.teamName),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
