import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_colors.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';

/// Puce de filtre ou de section (Tous / Joueurs / Coachs…) à la couleur du
/// club : pleine quand elle est sélectionnée, discrète sinon.
class ViroFilterChip extends StatelessWidget {
  const ViroFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.accent,
    this.compact = false,
    this.avatar,
  });

  /// Marque avant le libellé (ex. état d’un onglet de coach) ; décorative,
  /// l’appelant porte le libellé accessible.
  final Widget? avatar;

  /// Texte de la puce (via `AppCopy`).
  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;

  /// Couleur du club (défaut : `accentFill` de la palette).
  final Color? accent;

  /// Version dense (barre de filtres sur plusieurs rangées).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final fill = accent ?? palette.accentFill;
    final labelStyle = compact
        ? Theme.of(context).textTheme.labelSmall
        : const TextStyle();
    return FilterChip(
      avatar: avatar,
      label: Text(
        label,
        style: labelStyle?.copyWith(
          color: selected ? ViroColors.white : palette.readableAccent(fill),
          fontWeight: FontWeight.w600,
        ),
      ),
      selected: selected,
      onSelected: onSelected,
      showCheckmark: false,
      visualDensity: compact ? VisualDensity.compact : null,
      materialTapTargetSize:
          compact ? MaterialTapTargetSize.shrinkWrap : null,
      selectedColor: fill,
      backgroundColor: palette.surfaceSubtle,
      side: BorderSide(color: selected ? fill : palette.border),
      padding: compact
          ? const EdgeInsets.symmetric(
              horizontal: ViroSpacing.sm,
              vertical: ViroSpacing.xs,
            )
          : null,
    );
  }
}
