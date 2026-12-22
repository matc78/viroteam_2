import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_colors.dart';

/// Couleurs d'un bloc de la bande de classement : fond et texte.
typedef StandingsBandTone = ({Color background, Color foreground});

/// Association de couleurs de la bande de classement de la home : trois tons
/// qui alternent d'un bloc à l'autre, et le liseré ([edge]).
class StandingsBandPalette {
  const StandingsBandPalette({required this.tones, required this.edge});

  final List<StandingsBandTone> tones;
  final Color edge;

  /// Thème clair : rouge, rose, blanc.
  static const StandingsBandPalette light = StandingsBandPalette(
    edge: Color(0xFFE0123C),
    tones: [
      (background: Color(0xFFE0123C), foreground: ViroColors.white),
      (background: Color(0xFFFFB0CD), foreground: Color(0xFF7A0A2A)),
      (background: ViroColors.white, foreground: Color(0xFFD00F36)),
    ],
  );

  /// Thème sombre : une association tirée au sort à chaque ouverture de l'app
  /// (`standingsBandPaletteIndexProvider`).
  static const List<StandingsBandPalette> dark = [
    // Rouge néon.
    StandingsBandPalette(
      edge: Color(0xFFFF1F4B),
      tones: [
        (background: Color(0xFFFF1F4B), foreground: Color(0xFF22000A)),
        (background: Color(0xFFFF9CC4), foreground: Color(0xFF5C0626)),
        (background: ViroColors.white, foreground: Color(0xFFD3002F)),
      ],
    ),
    // Bleu électrique.
    StandingsBandPalette(
      edge: Color(0xFF19E3FF),
      tones: [
        (background: Color(0xFF1F6BFF), foreground: ViroColors.white),
        (background: Color(0xFF19E3FF), foreground: Color(0xFF00262E)),
        (background: ViroColors.white, foreground: Color(0xFF0B4BD1)),
      ],
    ),
    // Tout rose.
    StandingsBandPalette(
      edge: Color(0xFFFF1493),
      tones: [
        (background: Color(0xFFFF1493), foreground: Color(0xFF26000F)),
        (background: Color(0xFF5A0A3A), foreground: Color(0xFFFF8FCB)),
        (background: Color(0xFFFFC2E2), foreground: Color(0xFF8A0A50)),
      ],
    ),
    // Jaune fluo et noir.
    StandingsBandPalette(
      edge: Color(0xFFE6FF00),
      tones: [
        (background: Color(0xFFE6FF00), foreground: Color(0xFF1F2300)),
        (background: Color(0xFF11161F), foreground: Color(0xFFE6FF00)),
        (background: ViroColors.white, foreground: Color(0xFF11161F)),
      ],
    ),
    // Vert néon et nuit.
    StandingsBandPalette(
      edge: Color(0xFF2BFF88),
      tones: [
        (background: Color(0xFF2BFF88), foreground: Color(0xFF002B14)),
        (background: Color(0xFF06301F), foreground: Color(0xFF2BFF88)),
        (background: Color(0xFFD9FFE9), foreground: Color(0xFF04512A)),
      ],
    ),
    // Braise.
    StandingsBandPalette(
      edge: Color(0xFFFF7A00),
      tones: [
        (background: Color(0xFFFF7A00), foreground: Color(0xFF2B1200)),
        (background: Color(0xFF3A1004), foreground: Color(0xFFFF9A3D)),
        (background: Color(0xFFFF3B1F), foreground: Color(0xFF260300)),
      ],
    ),
  ];
}
