import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/widgets/common/viro_pressable.dart';

/// Ligne compacte du réglage « trophées piquants » d'une équipe : icône,
/// titre, bouton i (explication) et interrupteur (coupé par défaut).
class TeamLockerSpicyListTile extends StatelessWidget {
  const TeamLockerSpicyListTile({
    super.key,
    required this.enabled,
    required this.onChanged,
    this.onInfo,
  });

  /// Trophées piquants actifs pour l'équipe.
  final bool enabled;

  /// Reçoit la nouvelle valeur ; `null` désactive l'interrupteur.
  final ValueChanged<bool>? onChanged;

  /// Ouvre l'explication ; `null` masque le bouton i.
  final VoidCallback? onInfo;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final copy = AppCopy.clubLocker;
    final onInfo = this.onInfo;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: ViroSpacing.minTouchTarget),
      child: Row(
        children: [
          ViroIcon(
            ViroIcons.lockerGhost,
            size: ViroSpacing.buttonIconSize,
            color: palette.textSecondary,
          ),
          const SizedBox(width: ViroSpacing.sm),
          // Lu une seule fois, par l'interrupteur.
          Flexible(
            child: ExcludeSemantics(
              child: Text(
                copy.spicyToggleTitle,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: palette.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          if (onInfo != null)
            ViroPressable(
              onTap: onInfo,
              floating: false,
              label: copy.spicyInfoLabel,
              child: SizedBox.square(
                dimension: ViroSpacing.minTouchTarget,
                child: Center(
                  child: ViroIcon(
                    ViroIcons.info,
                    size: ViroSpacing.buttonIconSize,
                    color: palette.textMuted,
                  ),
                ),
              ),
            ),
          const Spacer(),
          Semantics(
            label: copy.spicyToggleTitle,
            child: Switch(value: enabled, onChanged: onChanged),
          ),
        ],
      ),
    );
  }
}
