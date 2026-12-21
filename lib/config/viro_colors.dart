import 'package:flutter/material.dart';

/// Tokens couleur — bleu profond, surfaces claires contrastées.
abstract final class ViroColors {
  // Primary (Deep Blue — palette assombrie)
  static const Color primary50 = Color(0xFFD4E4F4);
  static const Color primary100 = Color(0xFF9BB8DC);
  static const Color primary200 = Color(0xFF5E8DBF);
  static const Color primary400 = Color(0xFF1A5F9E);
  static const Color primary600 = Color(0xFF134A7D);
  static const Color primary800 = Color(0xFF0B3358);
  static const Color primary900 = Color(0xFF061F38);

  // Sport (formes décoratives d'arrière-plan)
  static const Color sportOrange = Color(0xFFFF6B2C);
  static const Color sportGreen = Color(0xFF22C55E);
  static const Color sportCyan = Color(0xFF0EA5E9);
  static const Color sportYellow = Color(0xFFFACC15);

  // Rang au classement (badge de position : podium puis 4e en chocolat)
  static const Color rankGold = Color(0xFFF5B301);
  static const Color rankSilver = Color(0xFFA8B0BC);
  static const Color rankBronze = Color(0xFFCD7F32);
  static const Color rankChocolate = Color(0xFF7B3F00);

  // Semantic
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color neutral = Color(0xFF6B7280);

  // Neutrals
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color gray50 = Color(0xFFF4F6F9);
  static const Color gray100 = Color(0xFFECEFF4);
  static const Color gray200 = Color(0xFFE2E6ED);
  static const Color gray300 = Color(0xFFC8CED8);
  static const Color gray400 = Color(0xFF8B95A5);
  static const Color gray600 = Color(0xFF4A5568);
  static const Color gray900 = Color(0xFF111827);

  // Surfaces & fond — blanc pur comme le portail web
  static const Color scaffold = white;
  static const Color scaffoldHighlight = white;
  static const Color scaffoldDepth = white;
  static const Color surface = Color(0xFFFAFCFE);
  static const Color surfaceCard = Color(0xFFFFFFFF);

  // Couleurs de rôle — paires vives gardées pour les accents (titres de
  // section, avatars) ; le badge de rôle utilise les couleurs d'identité
  // `role*` ci-dessous, en version douce.
  static const Color playerBadgeStart = Color(0xFF3B82F6);
  static const Color playerBadgeEnd = Color(0xFF1D4ED8);

  static const Color coachBadgeStart = Color(0xFFFB923C);
  static const Color coachBadgeEnd = Color(0xFFEA580C);

  static const Color parentBadgeStart = Color(0xFF34D399);
  static const Color parentBadgeEnd = Color(0xFF059669);

  static const Color adminBadgeStart = Color(0xFFA78BFA);
  static const Color adminBadgeEnd = Color(0xFF7C3AED);

  /// Couleurs d'identité des rôles (= `--color-role-*` du portail) : teinte
  /// de fond, texte et icône du badge de rôle doux.
  static const Color rolePlayer = playerBadgeStart;
  static const Color roleCoach = coachBadgeEnd;
  static const Color roleParent = parentBadgeEnd;
  static const Color roleAdmin = adminBadgeEnd;

  /// Membre (ni admin ni équipe) : gris neutre (= --color-gray-500).
  static const Color roleMember = Color(0xFF6B7586);

  /// Sparring (joueur non convoqué par défaut aux matchs) : gris argent
  /// (= --color-role-sparring), distingué de Membre par un liseré.
  static const Color roleSparring = Color(0xFF8A949E);

  /// Voile derrière une photo plein écran (identique en clair et en sombre).
  static const Color mediaScrim = primary900;

  // Boutons de connexion tiers — chartes Google / Apple (variantes claire et
  // sombre imposées par les marques, hors palette ViroTeam).
  static const Color googleLightFill = white;
  static const Color googleLightBorder = gray200;
  static const Color googleLightText = gray900;
  static const Color googleDarkFill = Color(0xFF131314);
  static const Color googleDarkBorder = Color(0xFF8E918F);
  static const Color googleDarkText = Color(0xFFE3E3E3);
  static const Color appleLightModeFill = gray900;
  static const Color appleLightModeText = white;
  static const Color appleDarkModeFill = white;
  static const Color appleDarkModeText = Color(0xFF000000);

  /// Encre sombre posée sur une couleur vive claire (couleur club, pastille) :
  /// identique en clair et en sombre puisque le fond ne change pas.
  static const Color inkOnVivid = gray900;
  static const Color brandInkOnVivid = primary900;
}
