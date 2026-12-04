import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_colors.dart';
import 'package:viro_team_v2/config/viro_palette.dart';

/// Tonalité d'un [ViroCountBadge].
enum ViroCountTone {
  /// Non-lus, éléments à voir (bleu de marque) : le cas par défaut.
  accent,

  /// Action en retard ou urgente (rouge) : réservé à ce cas.
  danger,
}

/// Compteur compact (non-lus, éléments en attente) : pastille pleine de
/// [size] px, texte blanc, plafonné à « 99+ ».
///
/// Seul compteur de l'app : mêmes taille, couleur et plafond partout.
class ViroCountBadge extends StatelessWidget {
  const ViroCountBadge({
    super.key,
    required this.count,
    this.tone = ViroCountTone.accent,
    this.outlineColor,
    this.semanticLabel,
  });

  /// Valeur affichée (plafonnée à [maxDisplayed]).
  final int count;

  /// Couleur du compteur.
  final ViroCountTone tone;

  /// Anneau de découpe quand le badge est posé sur un avatar ou une icône
  /// (couleur du fond dessous).
  final Color? outlineColor;

  /// Libellé lu par les lecteurs d'écran à la place du nombre seul.
  final String? semanticLabel;

  /// Hauteur (et largeur minimale) du compteur.
  static const double size = 18;

  /// Au-delà, le compteur affiche « 99+ ».
  static const int maxDisplayed = 99;

  /// Texte affiché pour [count] (« 99+ » au-delà de [maxDisplayed]).
  static String labelFor(int count) =>
      count > maxDisplayed ? '$maxDisplayed+' : '$count';

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final background = switch (tone) {
      ViroCountTone.accent => palette.accentFill,
      ViroCountTone.danger => ViroColors.error,
    };
    final foreground = switch (tone) {
      ViroCountTone.accent => palette.onAccent,
      ViroCountTone.danger => ViroColors.white,
    };
    final outline = outlineColor;
    final badge = Container(
      constraints: const BoxConstraints(minWidth: size, minHeight: size),
      padding: const EdgeInsets.symmetric(horizontal: 5),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(size),
        border: outline == null ? null : Border.all(color: outline, width: 2),
      ),
      child: Text(
        labelFor(count),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w800,
              fontSize: 10,
              height: 1,
            ),
      ),
    );
    final label = semanticLabel;
    if (label == null) return badge;
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: badge,
    );
  }
}
