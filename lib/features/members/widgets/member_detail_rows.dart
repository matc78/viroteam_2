import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/widgets/common/viro_pressable.dart';

/// Libellé de section de la fiche membre (titre majuscule).
class MemberSectionLabel extends StatelessWidget {
  const MemberSectionLabel({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    return Text(
      label.toUpperCase(),
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
        color: palette.brandText,
      ),
    );
  }
}

/// Ligne d'information (label / valeur) d'une carte de la fiche membre.
class MemberInfoRow extends StatelessWidget {
  const MemberInfoRow({
    super.key,
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: ViroSpacing.md,
        vertical: ViroSpacing.sm + 2,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: textTheme.bodyMedium?.copyWith(
                color: palette.textSecondary,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: palette.readableAccent(accent),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ligne d'action (label + sous-titre + chevron) d'une carte de la fiche
/// membre.
class MemberActionRow extends StatelessWidget {
  const MemberActionRow({
    super.key,
    required this.label,
    required this.accent,
    this.subtitle,
    this.loading = false,
    this.onTap,
  });

  final String label;
  final String? subtitle;
  final Color accent;
  final bool loading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final textTheme = Theme.of(context).textTheme;

    // Ligne posée dans une carte : pas d'ombre flottante (elle transparaît
    // en voile gris sous une ligne sans fond).
    return ViroPressable(
      onTap: onTap,
      floating: false,
      borderRadius: BorderRadius.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: ViroSpacing.md,
          vertical: ViroSpacing.sm + 2,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: textTheme.bodyMedium?.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                  if (loading)
                    Padding(
                      padding: const EdgeInsets.only(top: ViroSpacing.xs),
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: palette.readableAccent(accent),
                        ),
                      ),
                    )
                  else if (subtitle != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        subtitle!,
                        style: textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: palette.readableAccent(accent),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            ViroIcon(
              ViroIcons.chevronRight,
              size: 18,
              color: palette.readableAccent(accent),
            ),
          ],
        ),
      ),
    );
  }
}

/// Séparateur fin entre les lignes d'une carte de la fiche membre.
class MemberInfoDivider extends StatelessWidget {
  const MemberInfoDivider({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      color: color.withValues(alpha: 0.5),
    );
  }
}
