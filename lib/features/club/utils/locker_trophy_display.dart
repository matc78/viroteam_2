import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_colors.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/utils/locker_view.dart';

/// Habillage d'un trophée du vestiaire : textes, unité, icône et teinte.
abstract final class LockerTrophyDisplay {
  /// Titre du trophée (« Le métronome »).
  static String title(LockerTrophyKey key) {
    final copy = AppCopy.clubLocker;
    return switch (key) {
      LockerTrophyKey.presence => copy.presenceTitle,
      LockerTrophyKey.absences => copy.absencesTitle,
      LockerTrophyKey.convocations => copy.convocationsTitle,
      LockerTrophyKey.streak => copy.streakTitle,
      LockerTrophyKey.starts => copy.startsTitle,
      LockerTrophyKey.bench => copy.benchTitle,
      LockerTrophyKey.teamPresence => copy.teamPresenceTitle,
      LockerTrophyKey.teamAbsence => copy.teamAbsenceTitle,
      LockerTrophyKey.teamWinStreak => copy.teamWinStreakTitle,
      LockerTrophyKey.tribe => copy.tribeTitle,
      LockerTrophyKey.pillar => copy.pillarTitle,
    };
  }

  /// Ce que mesure le trophée, en une ligne.
  static String subtitle(LockerTrophyKey key) {
    final copy = AppCopy.clubLocker;
    return switch (key) {
      LockerTrophyKey.presence => copy.presenceSubtitle,
      LockerTrophyKey.absences => copy.absencesSubtitle,
      LockerTrophyKey.convocations => copy.convocationsSubtitle,
      LockerTrophyKey.streak => copy.streakSubtitle,
      LockerTrophyKey.starts => copy.startsSubtitle,
      LockerTrophyKey.bench => copy.benchSubtitle,
      LockerTrophyKey.teamPresence => copy.teamPresenceSubtitle,
      LockerTrophyKey.teamAbsence => copy.teamAbsenceSubtitle,
      LockerTrophyKey.teamWinStreak => copy.teamWinStreakSubtitle,
      LockerTrophyKey.tribe => copy.tribeSubtitle,
      LockerTrophyKey.pillar => copy.pillarSubtitle,
    };
  }

  /// Valeur affichée avec son unité (« 96 % », « 9 absences »).
  static String value(LockerTrophyKey key, int value) {
    final copy = AppCopy.clubLocker;
    return switch (key) {
      LockerTrophyKey.presence ||
      LockerTrophyKey.teamPresence ||
      LockerTrophyKey.teamAbsence ||
      LockerTrophyKey.pillar =>
        copy.presenceValue(value),
      LockerTrophyKey.absences => copy.absencesValue(value),
      LockerTrophyKey.convocations => copy.convocationsValue(value),
      LockerTrophyKey.streak => copy.streakValue(value),
      LockerTrophyKey.starts => copy.startsValue(value),
      LockerTrophyKey.bench => copy.benchValue(value),
      LockerTrophyKey.teamWinStreak => copy.winsValue(value),
      LockerTrophyKey.tribe => copy.playersValue(value),
    };
  }

  /// Icône Phosphor du trophée.
  static IconData icon(LockerTrophyKey key) => switch (key) {
        LockerTrophyKey.presence ||
        LockerTrophyKey.teamPresence =>
          ViroIcons.lockerCrown,
        LockerTrophyKey.absences ||
        LockerTrophyKey.teamAbsence =>
          ViroIcons.lockerGhost,
        LockerTrophyKey.convocations => ViroIcons.lockerSend,
        LockerTrophyKey.streak => ViroIcons.lockerBolt,
        LockerTrophyKey.starts => ViroIcons.lockerShirt,
        LockerTrophyKey.bench => ViroIcons.lockerBench,
        LockerTrophyKey.teamWinStreak => ViroIcons.lockerFlame,
        LockerTrophyKey.tribe => ViroIcons.lockerTribe,
        LockerTrophyKey.pillar => ViroIcons.trophy,
      };

  /// Couleur d'identité du trophée (fond doux + icône du même ton).
  static Color tone(LockerTrophyKey key) => switch (key) {
        LockerTrophyKey.presence ||
        LockerTrophyKey.teamPresence ||
        LockerTrophyKey.pillar =>
          ViroColors.rankGold,
        LockerTrophyKey.absences ||
        LockerTrophyKey.teamAbsence =>
          ViroColors.roleMember,
        LockerTrophyKey.convocations => ViroColors.sportCyan,
        LockerTrophyKey.streak => ViroColors.warning,
        LockerTrophyKey.starts => ViroColors.rolePlayer,
        LockerTrophyKey.bench => ViroColors.roleCoach,
        LockerTrophyKey.teamWinStreak => ViroColors.error,
        LockerTrophyKey.tribe => ViroColors.success,
      };

  /// Fond doux d'une teinte [tone] (icône de trophée, marche, encart).
  static Color softBackground(Color tone, ViroPalette palette) =>
      Color.lerp(palette.surfaceCard, tone, palette.isDark ? 0.26 : 0.16)!;

  /// Texte / icône lisible d'une teinte [tone] sur [softBackground].
  static Color softForeground(Color tone, ViroPalette palette) =>
      palette.isDark
          ? palette.readableAccent(tone)
          : Color.lerp(tone, palette.textPrimary, 0.42)!;

  /// Part de la barre d'une ligne de classement : [value] rapportée à la
  /// meilleure valeur [maxValue] (0 si aucune).
  static double barFraction(int value, int maxValue) =>
      maxValue <= 0 ? 0 : (value / maxValue).clamp(0, 1).toDouble();
}
