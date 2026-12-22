import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_motion.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/guide/providers/club_guide_anchors.dart';
import 'package:viro_team_v2/widgets/guide/viro_guide_target.dart';
import 'package:viro_team_v2/features/home/widgets/club_selector_bar.dart';
import 'package:viro_team_v2/features/home/widgets/club_selector_bar_items.dart';
import 'package:viro_team_v2/widgets/common/viro_pressable.dart';

/// Barre du bas quand l’utilisateur n’a qu’un club : pastille club large,
/// centrée en réservant la place du bouton chat de chaque côté.
class ClubSelectorBarSingleClub extends StatelessWidget {
  const ClubSelectorBarSingleClub({
    super.key,
    required this.clubItem,
    this.guideTarget = false,
    required this.bottomInset,
    this.onAddClub,
    this.chatButton,
  });

  final ClubSelectorBarItem clubItem;

  /// Pastille visée par le guide de lancement (club du guide).
  final bool guideTarget;
  final double bottomInset;
  final VoidCallback? onAddClub;
  final Widget? chatButton;

  @override
  Widget build(BuildContext context) {
    // Marge symétrique : la pastille reste centrée sans passer sous le chat.
    final sidePad =
        ViroSpacing.screenHorizontal +
        (chatButton != null
            ? ClubSelectorBar.chatButtonSize + ViroSpacing.sm
            : 0);

    return SizedBox(
      height: ClubSelectorBar.barHeight + bottomInset,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Stack(
          children: [
            Positioned.fill(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: sidePad),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: ViroGuideTarget(
                        anchorId: ClubGuideAnchors.homeClub,
                        enabled: guideTarget,
                        child: ClubSelectorBarHighlightItem(item: clubItem),
                      ),
                    ),
                    if (onAddClub != null)
                      ClubSelectorBarAddItem(
                        onTap: onAddClub!,
                        showLabelSpace: false,
                      ),
                  ],
                ),
              ),
            ),
            if (chatButton != null)
              Positioned(
                right: ViroSpacing.screenHorizontal,
                top: 0,
                bottom: 0,
                child: Center(child: chatButton),
              ),
          ],
        ),
      ),
    );
  }
}

/// Pastille large d’accès au club (logo, nom complet, invite « Ouvrir »).
class ClubSelectorBarHighlightItem extends StatelessWidget {
  const ClubSelectorBarHighlightItem({super.key, required this.item});

  final ClubSelectorBarItem item;

  static const double _height = 60;
  static const double _avatarSize = 44;
  static const double _maxWidth = 280;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final color = item.accentColor ?? palette.accentFill;
    final readableColor = palette.readableAccent(color);
    final badgeCount = item.badgeCount;

    final semanticParts = <String>[
      AppCopy.home.openClub,
      item.club.name,
      if (badgeCount != null && badgeCount > 0)
        '$badgeCount ${AppCopy.common.pending}',
    ];

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _maxWidth),
      child: ViroPressable(
        onTap: item.onTap,
        floating: false,
        borderRadius: BorderRadius.circular(_height / 2),
        label: semanticParts.join(', '),
        child: Container(
          height: _height,
          padding: const EdgeInsets.only(
            left: (_height - _avatarSize) / 2,
            right: ViroSpacing.md,
          ),
          decoration: BoxDecoration(
            color: palette.surfaceCard,
            borderRadius: BorderRadius.circular(_height / 2),
            border: Border.all(color: readableColor, width: 1.5),
            boxShadow: [
              ...ViroMotion.floatingShadow(
                palette,
                opacity: 0.16,
                blur: 12,
                y: 4,
              ),
              ...palette.neonBoxGlow(readableColor, blur: 10, alpha: 0.28),
            ],
          ),
          child: ExcludeSemantics(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClubSelectorBarAvatar(
                  club: item.club,
                  accentColor: color,
                  size: _avatarSize,
                  role: item.role,
                  badgeCount: badgeCount,
                  neonGlow: false,
                ),
                const SizedBox(width: ViroSpacing.sm),
                Flexible(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.club.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.titleSmall?.copyWith(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        AppCopy.home.openClub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.labelSmall?.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: ViroSpacing.sm),
                ViroIcon(
                  ViroIcons.chevronRight,
                  size: 18,
                  color: readableColor,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
