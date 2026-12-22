import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';

/// Dimensions et couleurs de l'overlay de guide (`lib/widgets/guide/`).
abstract final class ViroGuide {
  /// Marge autour de la cible découpée.
  static const double holePadding = ViroSpacing.sm;

  /// Arrondi de la découpe.
  static const double holeRadius = ViroSpacing.cardRadius;

  /// Largeur max de la bulle d'explication.
  static const double bubbleMaxWidth = 320;

  /// Hauteur du bas d'écran réservée à la barre Quitter / Passer : une cible
  /// qui y descend fait glisser la barre en haut.
  static const double exitBarZone = 120;

  /// Voile assombri (identique en clair et en sombre).
  static const Color scrimColor = Colors.black;
  static const double scrimOpacity = 0.6;
}

/// Délais du guide de lancement du club.
abstract final class ClubGuideTiming {
  /// Au-delà, une cible introuvable fait passer l'étape (`target_missing`).
  static const Duration targetTimeout = Duration(seconds: 3);

  /// Intervalle de recherche de la cible de l'étape.
  static const Duration targetPoll = Duration(milliseconds: 250);

  /// Pause sur une nouvelle page avant sa bulle : le temps de la découvrir.
  static const Duration revealDelay = Duration(milliseconds: 1500);

  /// Sans cible ni passage pendant ce délai, le guide ramène l'admin à un
  /// point de départ (accueil, page du club).
  static const Duration fallbackDelay = Duration(seconds: 1);
}
