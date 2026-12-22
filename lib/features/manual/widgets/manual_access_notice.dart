import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/manual/models/manual_requirement.dart';
import 'package:viro_team_v2/widgets/common/viro_card.dart';

/// Encadré qui remplace « Y aller » : pourquoi l'action n'est pas ouverte au
/// compte.
class ManualAccessNotice extends StatelessWidget {
  const ManualAccessNotice({super.key, required this.denial});

  final ManualDenial denial;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final copy = AppCopy.manual;
    return ViroCard(
      elevated: false,
      padding: const EdgeInsets.all(ViroSpacing.md),
      child: Row(
        children: [
          ViroIcon(ViroIcons.lock, color: palette.textMuted),
          const SizedBox(width: ViroSpacing.md),
          Expanded(
            child: Text(
              switch (denial) {
                ManualDenial.adminOnly => copy.deniedAdminOnly,
                ManualDenial.closedByClub => copy.deniedClosedByClub,
                ManualDenial.coachOnly => copy.deniedCoachOnly,
                ManualDenial.noTeam => copy.deniedNoTeam,
              },
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: palette.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
