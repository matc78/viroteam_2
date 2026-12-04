import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/models/training_feedback.dart';
import 'package:viro_team_v2/widgets/common/viro_card.dart';
import 'package:viro_team_v2/widgets/common/viro_status_badge.dart';

/// Entraînement passé dans la liste « Feedback entraînement » : date,
/// équipe et statut de mon retour (À faire / Envoyé / Flemme). L'appui long
/// ([onLongPress]) bascule la « flemme ».
class TrainingFeedbackEventListTile extends StatelessWidget {
  const TrainingFeedbackEventListTile({
    super.key,
    required this.title,
    required this.dateLabel,
    required this.status,
    this.teamLabel,
    this.onTap,
    this.onLongPress,
    this.attachedBelow = false,
  });

  /// Des retours de collègues suivent juste en dessous : marge réduite pour
  /// les coller à cette séance.
  final bool attachedBelow;

  /// Titre de l'entraînement.
  final String title;

  /// Date lisible (« mardi 25 novembre »).
  final String dateLabel;

  /// Équipe(s) concernée(s), si connues.
  final String? teamLabel;

  /// Statut de mon retour.
  final TrainingFeedbackStatus status;
  final VoidCallback? onTap;

  /// Bascule « flemme » (absent une fois le retour envoyé).
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final statusTone = switch (status) {
      TrainingFeedbackStatus.sent => ViroStatusTone.success,
      TrainingFeedbackStatus.todo => ViroStatusTone.warning,
      TrainingFeedbackStatus.skipped => ViroStatusTone.neutral,
    };
    final subtitle = [dateLabel, ?teamLabel].join(' · ');

    return Padding(
      padding: EdgeInsets.only(
        bottom: attachedBelow ? ViroSpacing.xs : ViroSpacing.sm,
      ),
      child: ViroCard(
        onTap: onTap,
        onLongPress: onLongPress,
        semanticLabel: AppCopy.training.eventSemantics(
          title: title,
          date: dateLabel,
          status: status,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: ViroSpacing.md,
          vertical: ViroSpacing.sm + 2,
        ),
        child: Row(
          children: [
            ViroIcon(ViroIcons.whistle, size: 20, color: palette.accent),
            const SizedBox(width: ViroSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.titleSmall?.copyWith(
                      color: palette.brandText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.bodySmall?.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: ViroSpacing.sm),
            ViroStatusBadge(
              label: AppCopy.training.statusLabel(status),
              tone: statusTone,
            ),
            const SizedBox(width: ViroSpacing.xs),
            ViroIcon(
              ViroIcons.chevronRight,
              size: 18,
              color: palette.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
