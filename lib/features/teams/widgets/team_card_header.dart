import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/models/club.dart';
import 'package:viro_team_v2/models/club_team.dart';
import 'package:viro_team_v2/services/federation/federation_provider.dart';
import 'package:viro_team_v2/utils/club_color.dart';
import 'package:viro_team_v2/widgets/common/viro_status_badge.dart';
import 'package:viro_team_v2/widgets/common/viro_team_category_dot.dart';

/// En-tête d'une carte d'équipe dépliable (Mes équipes, Gérer) : avatar,
/// nom, catégorie + effectif (toujours visibles) et pastille fédération si liée.
class TeamCardHeader extends StatelessWidget {
  const TeamCardHeader({
    super.key,
    required this.team,
    required this.club,
    required this.accent,
    this.categoryColor,
  });

  final ClubTeam team;
  final Club club;
  final Color accent;

  /// Couleur de la catégorie (pastille devant le résumé), `null` = aucune.
  final Color? categoryColor;

  static const double _avatarRadius = 22;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final accentText = palette.readableAccent(accent);
    final style = ClubAccentStyle(accent);

    final teamAvatar = team.avatarUrl?.trim();
    final clubLogo = club.logoUrl?.trim();
    final imageUrl = teamAvatar != null && teamAvatar.isNotEmpty
        ? teamAvatar
        : clubLogo != null && clubLogo.isNotEmpty
            ? clubLogo
            : null;

    final summary = [
      if (team.categoryLabel.isNotEmpty) team.categoryLabel,
      AppCopy.teams.rosterSummary(
        players: team.playerIds.length,
        coaches: team.coachIds.length,
        pending: team.pendingPlayerIds.length,
      ),
    ].join(' · ');

    return Row(
      children: [
        CircleAvatar(
          radius: _avatarRadius,
          backgroundColor: style.iconFill,
          backgroundImage: imageUrl != null ? NetworkImage(imageUrl) : null,
          child: imageUrl != null
              ? null
              : ViroIcon(ViroIcons.users, color: accentText),
        ),
        const SizedBox(width: ViroSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      team.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: accentText,
                      ),
                    ),
                  ),
                  if (team.federation != null) ...[
                    const SizedBox(width: ViroSpacing.xs),
                    ViroStatusBadge(
                      label: AppCopy.standings.federationBadge(
                        team.federation!.providerKind ??
                            FederationProvider.forSport(club.sport) ??
                            FederationProvider.ffvb,
                      ),
                      tone: ViroStatusTone.info,
                      icon: ViroIcons.trophyOutline,
                      compact: true,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  if (categoryColor case final dotColor?) ...[
                    ViroTeamCategoryDot(color: dotColor),
                    const SizedBox(width: ViroSpacing.xs),
                  ],
                  Expanded(
                    child: Text(
                      summary,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.bodySmall?.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
