import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';

/// Ligne de réglage « trophée du fantôme » d'une équipe : titre, explication
/// et interrupteur (coupé par défaut). Un seul libellé accessible pour la ligne.
class TeamLockerSpicyListTile extends StatelessWidget {
  const TeamLockerSpicyListTile({
    super.key,
    required this.enabled,
    required this.onChanged,
  });

  /// Trophée actif pour l'équipe.
  final bool enabled;

  /// Reçoit la nouvelle valeur ; `null` désactive l'interrupteur.
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final copy = AppCopy.clubLocker;
    final theme = Theme.of(context).textTheme;

    return Semantics(
      container: true,
      toggled: enabled,
      label: '${copy.spicyToggleTitle}. ${copy.spicyToggleSubtitle}',
      onTap: onChanged == null ? null : () => onChanged!(!enabled),
      child: ExcludeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: ViroSpacing.minTouchTarget),
          child: Row(
            children: [
              ViroIcon(
                ViroIcons.lockerGhost,
                color: palette.textSecondary,
              ),
              const SizedBox(width: ViroSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      copy.spicyToggleTitle,
                      style: theme.titleSmall?.copyWith(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      copy.spicyToggleSubtitle,
                      style: theme.bodySmall?.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: ViroSpacing.sm),
              Switch(value: enabled, onChanged: onChanged),
            ],
          ),
        ),
      ),
    );
  }
}
