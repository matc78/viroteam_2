import 'package:flutter/material.dart';

import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/widgets/club_context_avatar.dart';
import 'package:viro_team_v2/features/members/widgets/member_avatar.dart';
import 'package:viro_team_v2/models/club.dart';
import 'package:viro_team_v2/models/club_member.dart';
import 'package:viro_team_v2/widgets/common/viro_card.dart';
import 'package:viro_team_v2/widgets/common/viro_role_badge.dart';

/// En-tête de la vue famille (enfant sélectionné) : avatar, titre, badge
/// parent et métadonnées du club.
class ClubFamilyHeader extends StatelessWidget {
  const ClubFamilyHeader({
    super.key,
    required this.club,
    required this.accent,
    this.familyChild,
  });

  final Club club;
  final ClubMember? familyChild;
  final Color accent;

  String get _familyChildTitle {
    final child = familyChild;
    if (child == null) return club.name;
    final first = child.firstName?.trim() ?? '';
    if (first.isNotEmpty) return first;
    final full = child.fullName.trim();
    if (full.isNotEmpty) return full;
    return AppCopy.common.childFallback;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final palette = context.viroPalette;
    final isFamilyView = familyChild != null;
    final clubMeta = [
      if (isFamilyView) club.name,
      club.sport,
      if (club.city != null && club.city!.isNotEmpty) club.city,
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.all(ViroSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (isFamilyView)
            MemberAvatar(
              member: familyChild!,
              size: 72,
              accentColor: accent,
              showAccentBorder: true,
            )
          else
            ClubContextAvatar(
              club: club,
              accentColor: accent,
              size: 72,
              borderRadius: 18,
            ),
          const SizedBox(height: ViroSpacing.md),
          Text(
            isFamilyView ? _familyChildTitle : club.name,
            textAlign: TextAlign.center,
            style: theme.titleMedium?.copyWith(
              color: palette.brandText,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (isFamilyView) ...[
            const SizedBox(height: ViroSpacing.sm),
            const ViroRoleBadge(role: ViroRole.parent, compact: true),
            const SizedBox(height: ViroSpacing.sm),
            Text(
              AppCopy.club.familyFollowingChild(_familyChildTitle),
              textAlign: TextAlign.center,
              style: theme.bodyMedium?.copyWith(
                color: palette.brandText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            clubMeta,
            textAlign: TextAlign.center,
            style: theme.bodySmall?.copyWith(color: palette.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// Rappelle que la fiche club est ouverte en mode parent (infos enfant).
class ClubFamilyContextBanner extends StatelessWidget {
  const ClubFamilyContextBanner({super.key, required this.childLabel, required this.accent});

  final String childLabel;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final palette = context.viroPalette;
    final readableAccent = palette.readableAccent(accent);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        ViroSpacing.screenHorizontal,
        ViroSpacing.sm,
        ViroSpacing.screenHorizontal,
        0,
      ),
      child: ViroCard(
        accentColor: accent,
        elevated: false,
        padding: const EdgeInsets.symmetric(
          horizontal: ViroSpacing.md,
          vertical: ViroSpacing.sm + 2,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ViroIcon(ViroIcons.roleParent, size: 20, color: readableAccent),
            const SizedBox(width: ViroSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppCopy.members.parentOf(childLabel),
                    style: theme.labelLarge?.copyWith(
                      color: palette.brandText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    AppCopy.club.familyAccessHint,
                    style: theme.bodySmall?.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
