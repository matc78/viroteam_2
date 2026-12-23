import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_colors.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/copy/app_copy.dart';

/// Pastille rouge « il y a du nouveau », sans nombre, sur le coin haut droit de
/// [child] (icône ou carte). Un nombre → `ViroCountBadge`.
class ViroNewDot extends StatelessWidget {
  const ViroNewDot({
    super.key,
    required this.visible,
    required this.child,
    this.overhang = cardOverhang,
  });

  /// Affiche la pastille ; [child] seul sinon.
  final bool visible;
  final Widget child;

  /// Débord hors du coin ([cardOverhang] ou [iconOverhang]).
  final double overhang;

  /// Diamètre, anneau de découpe compris.
  static const double size = 12;

  /// Largeur de l'anneau, de la couleur du fond.
  static const double outlineWidth = 2;

  /// Débord sur une carte : pastille posée sur l'arrondi.
  static const double cardOverhang = 2;

  /// Débord sur une icône : le dessin reste lisible.
  static const double iconOverhang = 6;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    return Stack(
      clipBehavior: Clip.none,
      fit: StackFit.passthrough,
      children: [
        child,
        if (visible)
          Positioned(
            top: -overhang,
            right: -overhang,
            child: IgnorePointer(
              child: Semantics(
                label: AppCopy.common.newContent,
                child: Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    color: ViroColors.error,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: palette.background,
                      width: outlineWidth,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
