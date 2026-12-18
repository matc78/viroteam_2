import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_club_showcase.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/widgets/common/viro_pressable.dart';

/// Titre d'une section de la fiche club à plat, avec un lien optionnel
/// à droite (« Tout voir › », « Détail › »).
class ClubSectionHeading extends StatelessWidget {
  const ClubSectionHeading({
    super.key,
    required this.title,
    this.actionLabel,
    this.actionSemantics,
    this.onAction,
  });

  final String title;
  final String? actionLabel;

  /// Libellé accessible du lien (sinon [actionLabel]).
  final String? actionSemantics;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final label = actionLabel;
    final action = onAction;
    final linkColor = palette.readableAccent(palette.accent);
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: theme.titleMedium?.copyWith(
                fontSize: ViroClubShowcase.blockTitleSize,
                fontWeight: FontWeight.w800,
                color: palette.textPrimary,
              ),
            ),
          ),
        ),
        if (label != null && action != null)
          ViroPressable(
            onTap: action,
            floating: false,
            label: actionSemantics ?? label,
            child: ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: ViroSpacing.sm,
                  vertical: ViroSpacing.sm + 4,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      style: theme.labelLarge?.copyWith(
                        color: linkColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    ViroIcon(
                      ViroIcons.chevronRight,
                      size: ViroSpacing.md,
                      color: linkColor,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
