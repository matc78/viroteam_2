import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/widgets/common/viro_card.dart';

/// Ligne des réglages « Course au plus accro » : interrupteur on/off et ce
/// que ça mesure. [onChanged] `null` = interrupteur désactivé.
/// [restrictedReason] (compte de moins de 15 ans) remplace le sous-titre,
/// que l'interrupteur reste actif (retrait encore possible) ou non. Le
/// libellé accessible est celui de l'interrupteur (titre + sous-titre).
class UsageStatsOptInListTile extends StatelessWidget {
  const UsageStatsOptInListTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.restrictedReason,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  /// Explication affichée à la place de [subtitle] quand elle est fournie.
  final String? restrictedReason;

  @override
  Widget build(BuildContext context) {
    return ViroCard(
      padding: const EdgeInsets.symmetric(
        horizontal: ViroSpacing.md,
        vertical: ViroSpacing.xs,
      ),
      child: SwitchListTile.adaptive(
        contentPadding: EdgeInsets.zero,
        title: Text(title),
        subtitle: Text(restrictedReason ?? subtitle),
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}
