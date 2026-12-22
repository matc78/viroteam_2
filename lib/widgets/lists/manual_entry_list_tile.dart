import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_manual.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/manual/models/manual_entry.dart';
import 'package:viro_team_v2/features/manual/widgets/manual_capture_frame.dart';
import 'package:viro_team_v2/widgets/common/viro_card.dart';
import 'package:viro_team_v2/widgets/common/viro_status_badge.dart';

/// Fiche du mode d'emploi dans une liste : vignette, titre, résumé et pastille
/// Admin si seul un droit club ouvre l'action.
class ManualEntryListTile extends StatelessWidget {
  const ManualEntryListTile({
    super.key,
    required this.entry,
    required this.onTap,
  });

  final ManualEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final adminOnly = entry.requirement.isAdminOnly;
    return ViroCard(
      onTap: onTap,
      margin: const EdgeInsets.only(bottom: ViroSpacing.sm),
      padding: const EdgeInsets.all(ViroSpacing.sm),
      semanticLabel: [
        entry.copy.title,
        entry.copy.summary,
        if (adminOnly) AppCopy.manual.adminBadge,
      ].join(', '),
      child: ExcludeSemantics(
        child: Row(
          children: [
            ManualCaptureThumb(
              entry: entry,
              width: ViroManual.tileThumbWidth,
              height: ViroManual.tileThumbHeight,
            ),
            const SizedBox(width: ViroSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.copy.title,
                    style: theme.labelLarge?.copyWith(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: ViroSpacing.xs),
                  Text(
                    entry.copy.summary,
                    style: theme.bodySmall?.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                  if (adminOnly) ...[
                    const SizedBox(height: ViroSpacing.xs),
                    ViroStatusBadge(
                      label: AppCopy.manual.adminBadge,
                      compact: true,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: ViroSpacing.sm),
            ViroIcon(ViroIcons.chevronRight, color: palette.textMuted),
          ],
        ),
      ),
    );
  }
}
