import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_colors.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/features/home/widgets/club_selector_bar.dart';

/// Fond « verre dépoli » sous la barre : le contenu qui défile dessous se
/// floute et se fond progressivement dans le fond d’écran, sans bord net.
///
/// Le fondu démarre au milieu des boutons ([_fadeTop]) : un seul flou, dont
/// l’intensité est masquée par un dégradé (0 en haut → plein en bas), et un
/// voile qui monte en douceur (courbe en t²) jusqu’à 50 % en bas de l’écran.
class ClubSelectorBarBackground extends StatelessWidget {
  const ClubSelectorBarBackground({super.key, required this.child});

  final Widget child;

  /// Le fondu démarre à mi-hauteur des boutons (centrés dans la barre).
  static const double _fadeTop = ClubSelectorBar.barHeight / 2 - 80;
  static const double _blur = 200;
  static const double _veilBottomAlpha = 2;

  /// Positions du dégradé ; l’opacité suit t² (départ imperceptible).
  static const List<double> _stops = [0, 0.2, 0.4, 0.6, 0.8, 1];

  @override
  Widget build(BuildContext context) {
    final background = context.viroPalette.background;
    final easedStops = [for (final t in _stops) t * t];
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          top: _fadeTop,
          child: IgnorePointer(
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Flou masqué : aucun bord net, il apparaît progressivement.
                ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (bounds) => LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      for (final alpha in easedStops)
                        ViroColors.white.withValues(alpha: alpha),
                    ],
                    stops: _stops,
                  ).createShader(bounds),
                  child: ClipRect(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: _blur, sigmaY: _blur),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        for (final alpha in easedStops)
                          background.withValues(
                            alpha: alpha * _veilBottomAlpha,
                          ),
                      ],
                      stops: _stops,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        child,
      ],
    );
  }
}
