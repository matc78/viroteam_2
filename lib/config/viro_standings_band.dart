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

  /// Association du moment : rouge si un changement de rang n'a pas été vu
  /// ([hasNews]), bleue sinon ; plus claire en thème sombre ([isDark]).
  static StandingsBandPalette of({
    required bool isDark,
    required bool hasNews,
  }) {
    if (hasNews) return isDark ? newsDark : newsLight;
    return isDark ? calmDark : calmLight;
  }

  /// Rien de nouveau, thème clair : bleus et blanc.
  static const StandingsBandPalette calmLight = StandingsBandPalette(
    edge: Color(0xFF1557C0),
    tones: [
      (background: Color(0xFF1557C0), foreground: ViroColors.white),
      (background: Color(0xFFB3D4FF), foreground: Color(0xFF0A2F6B)),
      (background: ViroColors.white, foreground: Color(0xFF1557C0)),
    ],
  );

  /// Rien de nouveau, thème sombre : bleus plus clairs et blanc.
  static const StandingsBandPalette calmDark = StandingsBandPalette(
    edge: Color(0xFF5FB0FF),
    tones: [
      (background: Color(0xFF5FB0FF), foreground: Color(0xFF001B3A)),
      (background: Color(0xFFC2E1FF), foreground: Color(0xFF0A3A73)),
      (background: ViroColors.white, foreground: Color(0xFF0B4BD1)),
    ],
  );

  /// Changement de rang pas encore vu, thème clair : rouge, rose, blanc.
  static const StandingsBandPalette newsLight = StandingsBandPalette(
    edge: Color(0xFFE0123C),
    tones: [
      (background: Color(0xFFE0123C), foreground: ViroColors.white),
      (background: Color(0xFFFFB0CD), foreground: Color(0xFF7A0A2A)),
      (background: ViroColors.white, foreground: Color(0xFFD00F36)),
    ],
  );

  /// Changement de rang pas encore vu, thème sombre : rouge néon, rose, blanc.
  static const StandingsBandPalette newsDark = StandingsBandPalette(
    edge: Color(0xFFFF1F4B),
    tones: [
      (background: Color(0xFFFF1F4B), foreground: Color(0xFF22000A)),
      (background: Color(0xFFFF9CC4), foreground: Color(0xFF5C0626)),
      (background: ViroColors.white, foreground: Color(0xFFD3002F)),
    ],
  );
}
