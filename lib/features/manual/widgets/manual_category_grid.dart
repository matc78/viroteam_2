import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_manual.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/manual/models/manual_entry.dart';
import 'package:viro_team_v2/features/manual/widgets/manual_featured_card.dart';
import 'package:viro_team_v2/widgets/common/viro_card.dart';
import 'package:viro_team_v2/widgets/common/viro_status_badge.dart';

/// Rubriques en deux colonnes ; une rubrique sans fiche visible n'apparaît
/// pas.
class ManualCategoryGrid extends StatelessWidget {
  const ManualCategoryGrid({
    super.key,
    required this.entries,
    required this.onTap,
  });

  /// Fiches visibles, toutes rubriques confondues.
  final List<ManualEntry> entries;
  final ValueChanged<ManualCategory> onTap;

  @override
  Widget build(BuildContext context) {
    final cards = <Widget>[];
    for (final category in ManualCategory.values) {
      final own = [
        for (final entry in entries)
          if (entry.category == category) entry,
      ];
      if (own.isEmpty) continue;
      cards.add(
        _CategoryCard(
          category: category,
          count: own.length,
          adminOnly: own.every((entry) => entry.requirement.isAdminOnly),
          onTap: () => onTap(category),
        ),
      );
    }
    return Column(
      children: [
        for (var i = 0; i < cards.length; i += 2)
          Padding(
            padding: const EdgeInsets.only(bottom: ViroSpacing.sm),
            // Deux cartes de même hauteur, même en grands caractères.
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: cards[i]),
                  const SizedBox(width: ViroSpacing.sm),
                  Expanded(
                    child: i + 1 < cards.length
                        ? cards[i + 1]
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.category,
    required this.count,
    required this.adminOnly,
    required this.onTap,
  });

  final ManualCategory category;
  final int count;
  final bool adminOnly;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final copy = AppCopy.manual;
    final name = copy.categoryName(category.id);
    return ViroCard(
      onTap: onTap,
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(ViroSpacing.md),
      backgroundColor: manualTint(palette, category.tone.color),
      semanticLabel: [
        name,
        copy.entryCount(count),
        if (adminOnly) copy.adminBadge,
      ].join(', '),
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ViroIcon(
              category.icon,
              size: ViroManual.categoryIconSize,
              color: palette.readableAccent(category.tone.color),
            ),
            const SizedBox(height: ViroSpacing.sm),
            Text(
              name,
              style: theme.labelLarge?.copyWith(
                color: palette.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              copy.entryCount(count),
              style: theme.bodySmall?.copyWith(color: palette.textSecondary),
            ),
            if (adminOnly) ...[
              const SizedBox(height: ViroSpacing.xs),
              ViroStatusBadge(label: copy.adminBadge, compact: true),
            ],
          ],
        ),
      ),
    );
  }
}
