import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/models/planning_notice.dart';
import 'package:viro_team_v2/widgets/common/viro_card.dart';

/// Tuile d’une notice planning FFVB (acquitter ou rétablir).
class PlanningNoticeListTile extends StatelessWidget {
  /// Crée la tuile notice.
  const PlanningNoticeListTile({
    super.key,
    required this.notice,
    required this.onAcknowledge,
    this.onRestore,
    this.busy = false,
  });

  final PlanningNotice notice;
  final VoidCallback onAcknowledge;
  final VoidCallback? onRestore;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final title = notice.isRestore
        ? AppCopy.planning.federationNoticeRestoreTitle
        : AppCopy.planning.federationNoticeAppliedTitle;
    final opponent = notice.opponentName?.trim();

    return Padding(
      padding: const EdgeInsets.only(bottom: ViroSpacing.sm),
      child: ViroCard(
        padding: const EdgeInsets.all(ViroSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.titleSmall?.copyWith(
                color: palette.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (opponent != null && opponent.isNotEmpty) ...[
              const SizedBox(height: ViroSpacing.xs),
              Text(
                AppCopy.planning.federationNoticeOpponent(opponent),
                style: theme.bodySmall?.copyWith(color: palette.textSecondary),
              ),
            ],
            const SizedBox(height: ViroSpacing.xs),
            Text(
              notice.summary,
              style: theme.bodyMedium?.copyWith(color: palette.textPrimary),
            ),
            const SizedBox(height: ViroSpacing.sm),
            if (notice.isRestore)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: busy ? null : onAcknowledge,
                      child: Text(
                        AppCopy.planning.federationNoticeKeepCanceled,
                      ),
                    ),
                  ),
                  const SizedBox(width: ViroSpacing.sm),
                  Expanded(
                    child: FilledButton(
                      onPressed: busy || onRestore == null ? null : onRestore,
                      child: Text(AppCopy.planning.federationNoticeRestore),
                    ),
                  ),
                ],
              )
            else
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: busy ? null : onAcknowledge,
                  child: Text(AppCopy.planning.federationNoticeAck),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
