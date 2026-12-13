import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/members/widgets/member_avatar.dart';
import 'package:viro_team_v2/models/club_member.dart';
import 'package:viro_team_v2/utils/club_color.dart';
import 'package:viro_team_v2/widgets/common/viro_role_badge.dart';

/// En-tête de la fiche membre : avatar, nom, badge de rôle et sous-titre,
/// sur un dégradé aux couleurs du club.
class MemberDetailProfileHeader extends StatelessWidget {
  const MemberDetailProfileHeader({
    super.key,
    required this.member,
    required this.accent,
    required this.accentStyle,
    required this.subtitle,
  });

  final ClubMember member;
  final Color accent;
  final ClubAccentStyle accentStyle;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        ViroSpacing.md,
        ViroSpacing.sm,
        ViroSpacing.md,
        ViroSpacing.lg,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accentStyle.surfaceTint,
            accentStyle.chipFill.withValues(alpha: 0.35),
            palette.surfaceCard,
          ],
        ),
        borderRadius: BorderRadius.circular(ViroSpacing.cardRadius),
        border: Border.all(color: accentStyle.border),
      ),
      child: Column(
        children: [
          MemberAvatar(member: member, accentColor: accent, size: 64),
          const SizedBox(height: ViroSpacing.sm),
          Text(
            member.fullName.isNotEmpty
                ? member.fullName
                : AppCopy.members.unnamed,
            textAlign: TextAlign.center,
            style: textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: palette.brandText,
            ),
          ),
          const SizedBox(height: ViroSpacing.xs),
          ViroRoleBadge(
            role: viroRoleFromBadge(member.primaryBadge),
            compact: true,
          ),
          const SizedBox(height: ViroSpacing.xs),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(color: palette.textSecondary),
          ),
        ],
      ),
    );
  }
}
