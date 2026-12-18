import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';

/// Ligne de « Ta saison » sur la fiche club : petite icône teintée, chiffre
/// en gras (« 92 % ») puis son détail (« de présence · 4e de l'équipe »).
/// Lecture seule : le lien « Détail » de la section mène au vestiaire.
class ClubSeasonSummaryListTile extends StatelessWidget {
  const ClubSeasonSummaryListTile({
    super.key,
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;

  /// Chiffre mis en avant.
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: ViroSpacing.xs),
        child: Row(
          children: [
            ViroIcon(
              icon,
              size: ViroSpacing.lg - 4,
              color: palette.readableAccent(palette.accent),
            ),
            const SizedBox(width: ViroSpacing.sm + 2),
            Text(
              title,
              style: theme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(width: ViroSpacing.xs + 2),
            Expanded(
              child: Text(
                detail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.bodySmall?.copyWith(color: palette.textSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
