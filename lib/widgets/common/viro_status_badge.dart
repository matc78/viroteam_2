import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_colors.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';

/// Tonalité d'un [ViroStatusBadge] (mêmes tons que `StatusBadge` du portail).
enum ViroStatusTone { neutral, info, success, warning, danger }

/// Badge de statut compact (« Payé », « En retard », « Nouveau », « 3 à
/// relancer »…) : pilule à fond teinté, texte coloré, sans dégradé ni ombre.
///
/// Seul badge texte de l'app hors rôles (`ViroRoleBadge`) et compteurs
/// (`ViroCountBadge`) : toute nouvelle pastille de statut passe par lui.
class ViroStatusBadge extends StatelessWidget {
  const ViroStatusBadge({
    super.key,
    required this.label,
    this.tone = ViroStatusTone.neutral,
    this.dot = false,
    this.icon,
    this.compact = false,
  });

  /// Texte du badge (via `AppCopy`).
  final String label;

  /// Couleur du statut.
  final ViroStatusTone tone;

  /// Pastille de couleur avant le texte.
  final bool dot;

  /// Icône décorative avant le texte (ex. trophée fédération).
  final IconData? icon;

  /// Taille réduite (méta d'une tuile dense).
  final bool compact;

  /// Hauteur minimale d'un badge standard.
  static const double height = 22;

  /// Hauteur minimale d'un badge [compact].
  static const double compactHeight = 18;

  /// Couleurs (fond, texte, pastille) d'un [tone] dans la [palette].
  static ({Color background, Color foreground, Color dot}) colorsFor(
    ViroStatusTone tone,
    ViroPalette palette,
  ) {
    Color tint(Color base, double amount) =>
        Color.lerp(palette.surfaceCard, base, amount)!;
    final strength = palette.isDark ? 0.22 : 0.14;
    return switch (tone) {
      ViroStatusTone.neutral => (
          background: palette.surfaceMuted,
          foreground: palette.textSecondary,
          dot: palette.textMuted,
        ),
      ViroStatusTone.info => (
          background: tint(palette.accent, strength),
          foreground: palette.brandText,
          dot: palette.accent,
        ),
      ViroStatusTone.success => (
          background: tint(ViroColors.success, strength),
          foreground: palette.successText,
          dot: ViroColors.success,
        ),
      ViroStatusTone.warning => (
          background: tint(ViroColors.warning, strength),
          foreground: palette.warningText,
          dot: ViroColors.warning,
        ),
      ViroStatusTone.danger => (
          background: tint(ViroColors.error, strength),
          foreground: palette.errorText,
          dot: ViroColors.error,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = colorsFor(tone, context.viroPalette);
    final fontSize = compact ? 10.5 : 11.5;
    return Container(
      constraints: BoxConstraints(minHeight: compact ? compactHeight : height),
      padding: EdgeInsets.symmetric(horizontal: compact ? 7 : 9),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: colors.dot,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
          ],
          if (icon != null) ...[
            ViroIcon(icon!, size: fontSize + 1, color: colors.foreground),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colors.foreground,
                    fontWeight: FontWeight.w600,
                    fontSize: fontSize,
                    height: 1.2,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
