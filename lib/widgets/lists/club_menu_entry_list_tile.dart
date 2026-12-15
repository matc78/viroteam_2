import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_club_showcase.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/utils/club_color.dart';
import 'package:viro_team_v2/widgets/common/viro_count_badge.dart';
import 'package:viro_team_v2/widgets/common/viro_pressable.dart';

/// Ligne du menu du club : pastille d'icône teintée, libellé, compteur
/// optionnel. Un seul libellé accessible pour toute la ligne.
class ClubMenuEntryListTile extends StatelessWidget {
  const ClubMenuEntryListTile({
    super.key,
    required this.label,
    required this.icon,
    required this.accentColor,
    required this.onTap,
    this.badgeCount = 0,
  });

  final String label;
  final IconData icon;

  /// Couleur du club : teinte la pastille d'icône.
  final Color accentColor;
  final VoidCallback onTap;

  /// Compteur affiché à droite (0 : aucun).
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final style = ClubAccentStyle(accentColor);
    final radius = BorderRadius.circular(ViroSpacing.cardRadius);

    return ViroPressable(
      onTap: onTap,
      borderRadius: radius,
      floating: false,
      label: badgeCount > 0
          ? AppCopy.club.menuEntryWithCount(label, badgeCount)
          : label,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: ViroSpacing.sm,
          vertical: ViroSpacing.xs,
        ),
        child: ExcludeSemantics(
          child: Row(
            children: [
              SizedBox(
                width: ViroClubShowcase.menuEntryIconTile,
                height: ViroClubShowcase.menuEntryIconTile,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: style.iconFill,
                    borderRadius: BorderRadius.circular(
                      ViroClubShowcase.menuEntryIconRadius,
                    ),
                  ),
                  child: ViroIcon(
                    icon,
                    size: ViroClubShowcase.menuEntryIconSize,
                    color: palette.readableAccent(accentColor),
                  ),
                ),
              ),
              const SizedBox(width: ViroSpacing.sm),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: palette.brandText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (badgeCount > 0) ...[
                const SizedBox(width: ViroSpacing.sm),
                ViroCountBadge(count: badgeCount),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
