import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_manual.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/manual/models/manual_entry.dart';
import 'package:viro_team_v2/features/manual/widgets/manual_capture_frame.dart';
import 'package:viro_team_v2/widgets/common/viro_card.dart';

/// Carte « À la une » en tête du mode d'emploi, aux couleurs de la rubrique.
class ManualFeaturedCard extends StatelessWidget {
  const ManualFeaturedCard({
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
    final tone = entry.category.tone.color;
    return ViroCard(
      onTap: onTap,
      semanticLabel:
          '${AppCopy.manual.featuredLabel}, ${entry.copy.title}, '
          '${entry.copy.summary}',
      accentColor: tone,
      backgroundColor: manualTint(palette, tone),
      child: ExcludeSemantics(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppCopy.manual.featuredLabel,
                    style: theme.labelSmall?.copyWith(
                      color: palette.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: ViroSpacing.xs),
                  Text(
                    entry.copy.title,
                    style: theme.titleMedium?.copyWith(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: ViroSpacing.sm),
                  Text(
                    entry.copy.summary,
                    style: theme.bodyMedium?.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: ViroSpacing.md),
            ManualCaptureThumb(
              entry: entry,
              width: ViroManual.featuredThumbWidth,
              height: ViroManual.featuredThumbHeight,
            ),
          ],
        ),
      ),
    );
  }
}

/// Fond de carte légèrement teinté de la couleur [tone] d'une rubrique.
Color manualTint(ViroPalette palette, Color tone) => Color.alphaBlend(
  tone.withValues(alpha: ViroManual.tintOpacity),
  palette.surfaceCard,
);
