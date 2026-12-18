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
      LockerTrophyKey.quickest => copy.quickestTitle,
      LockerTrophyKey.slowest => copy.slowestTitle,
      LockerTrophyKey.mostTime => copy.mostTimeTitle,
      LockerTrophyKey.mostOpens => copy.mostOpensTitle,
      LockerTrophyKey.goldenFinger => copy.goldenFingerTitle,
    };
  }

  /// Nom court du trophée sous une tête d'affiche (« Métronome »).
  static String shortTitle(LockerTrophyKey key) {
    final copy = AppCopy.clubLocker;
    return switch (key) {
      LockerTrophyKey.presence => copy.presenceShort,
      LockerTrophyKey.absences => copy.absencesShort,
      LockerTrophyKey.convocations => copy.convocationsShort,
      LockerTrophyKey.streak => copy.streakShort,
      LockerTrophyKey.starts => copy.startsShort,
      LockerTrophyKey.bench => copy.benchShort,
      LockerTrophyKey.teamPresence => copy.teamPresenceShort,
      LockerTrophyKey.teamAbsence => copy.teamAbsenceShort,
      LockerTrophyKey.teamWinStreak => copy.teamWinStreakShort,
      LockerTrophyKey.tribe => copy.tribeShort,
      LockerTrophyKey.pillar => copy.pillarShort,
      LockerTrophyKey.quickest => copy.quickestShort,
      LockerTrophyKey.slowest => copy.slowestShort,
      LockerTrophyKey.mostTime => copy.mostTimeShort,
      LockerTrophyKey.mostOpens => copy.mostOpensShort,
      LockerTrophyKey.goldenFinger => copy.goldenFingerShort,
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
      LockerTrophyKey.quickest => copy.quickestSubtitle,
      LockerTrophyKey.slowest => copy.slowestSubtitle,
      LockerTrophyKey.mostTime => copy.mostTimeSubtitle,
      LockerTrophyKey.mostOpens => copy.mostOpensSubtitle,
      LockerTrophyKey.goldenFinger => copy.goldenFingerSubtitle,
    };
  }

  /// Valeur affichée avec son unité (« 96 % », « 9 absences »).
  static String value(LockerTrophyKey key, int value) {
    final copy = AppCopy.clubLocker;
    return switch (key) {
      LockerTrophyKey.presence ||
      LockerTrophyKey.teamPresence ||
      LockerTrophyKey.teamAbsence ||
      LockerTrophyKey.pillar => copy.presenceValue(value),
      LockerTrophyKey.absences => copy.absencesValue(value),
      LockerTrophyKey.convocations => copy.convocationsValue(value),
      LockerTrophyKey.streak => copy.streakValue(value),
      LockerTrophyKey.starts => copy.startsValue(value),
      LockerTrophyKey.bench => copy.benchValue(value),
      LockerTrophyKey.teamWinStreak => copy.winsValue(value),
      LockerTrophyKey.tribe => copy.playersValue(value),
      LockerTrophyKey.quickest ||
      LockerTrophyKey.slowest => copy.leadValue(Duration(seconds: value)),
      LockerTrophyKey.mostTime => copy.timeValue(value),
      LockerTrophyKey.mostOpens => copy.opensValue(value),
      LockerTrophyKey.goldenFinger => copy.tapsValue(value),
    };
  }

  /// Valeur affichée d'une ligne, score court sans verbe : comme [value],
  /// sauf la réactivité, qui montre le délai médian de réponse après la
  /// convocation (ce qui classe). Éclair : la durée seule (« 14 min ») ;
  /// retardataire : « N sans réponse » s'il en a, sinon « 2 j de délai ».
  static String rowValue(LockerTrophyKey key, LockerRow row) {
    if (key != LockerTrophyKey.quickest && key != LockerTrophyKey.slowest) {
      return value(key, row.value);
    }
    final copy = AppCopy.clubLocker;
    final delay = copy.leadValue(Duration(seconds: row.value));
    if (key == LockerTrophyKey.quickest) return delay;
    final unanswered = row.unanswered ?? 0;
    if (unanswered > 0) return copy.unansweredValue(unanswered);
    return copy.delayRowValue(delay);
  }

  /// Icône Phosphor du trophée.
  static IconData icon(LockerTrophyKey key) => switch (key) {
    LockerTrophyKey.presence ||
    LockerTrophyKey.teamPresence => ViroIcons.lockerCrown,
    LockerTrophyKey.absences ||
    LockerTrophyKey.teamAbsence => ViroIcons.lockerGhost,
    LockerTrophyKey.convocations => ViroIcons.lockerSend,
    LockerTrophyKey.streak => ViroIcons.lockerBolt,
    LockerTrophyKey.starts => ViroIcons.lockerShirt,
    LockerTrophyKey.bench => ViroIcons.lockerBench,
    LockerTrophyKey.teamWinStreak => ViroIcons.lockerFlame,
    LockerTrophyKey.tribe => ViroIcons.lockerTribe,
    LockerTrophyKey.pillar => ViroIcons.trophy,
    LockerTrophyKey.quickest => ViroIcons.lockerQuick,
    LockerTrophyKey.slowest => ViroIcons.lockerSlow,
    LockerTrophyKey.mostTime => ViroIcons.lockerScreenTime,
    LockerTrophyKey.mostOpens => ViroIcons.lockerOpens,
    LockerTrophyKey.goldenFinger => ViroIcons.lockerTap,
  };

  /// Couleur d'identité du trophée (fond doux + icône du même ton).
  static Color tone(LockerTrophyKey key) => switch (key) {
    LockerTrophyKey.presence ||
    LockerTrophyKey.teamPresence ||
    LockerTrophyKey.pillar => ViroColors.rankGold,
    LockerTrophyKey.absences ||
    LockerTrophyKey.teamAbsence => ViroColors.roleMember,
    LockerTrophyKey.convocations => ViroColors.sportCyan,
    LockerTrophyKey.streak => ViroColors.warning,
    LockerTrophyKey.starts => ViroColors.rolePlayer,
    LockerTrophyKey.bench => ViroColors.roleCoach,
    LockerTrophyKey.teamWinStreak => ViroColors.error,
    LockerTrophyKey.tribe => ViroColors.success,
    LockerTrophyKey.quickest => ViroColors.sportYellow,
    LockerTrophyKey.slowest => ViroColors.rankChocolate,
    LockerTrophyKey.mostTime => ViroColors.sportOrange,
    LockerTrophyKey.mostOpens => ViroColors.sportGreen,
    LockerTrophyKey.goldenFinger => ViroColors.rankGold,
  };

  /// Fond doux d'une teinte [tone] (icône de trophée, marche, encart).
  static Color softBackground(Color tone, ViroPalette palette) =>
      Color.lerp(palette.surfaceCard, tone, palette.isDark ? 0.26 : 0.16)!;

  /// Texte / icône lisible d'une teinte [tone] sur [softBackground].
  static Color softForeground(Color tone, ViroPalette palette) => palette.isDark
      ? palette.readableAccent(tone)
      : Color.lerp(tone, palette.textPrimary, 0.42)!;

  /// Part de la barre d'une ligne de classement : [value] rapportée à la
  /// meilleure valeur [maxValue] (0 si aucune).
  static double barFraction(int value, int maxValue) =>
      maxValue <= 0 ? 0 : (value / maxValue).clamp(0, 1).toDouble();

  /// Trophées où la plus petite valeur gagne (délai de réponse de l'éclair).
  static bool lowerIsBetter(LockerTrophyKey key) =>
      key == LockerTrophyKey.quickest;

  /// Barre d'une ligne du classement de [key] : le meilleur est toujours le
  /// plus plein. Valeur haute gagnante : [value] / max ; valeur basse gagnante
  /// (éclair) : min / [value] parmi [rankedValues] (les classés).
  static double barFractionFor(
    LockerTrophyKey key,
    int value,
    Iterable<int> rankedValues,
  ) {
    if (rankedValues.isEmpty) return 0;
    if (!lowerIsBetter(key)) {
      return barFraction(value, rankedValues.reduce((a, b) => a > b ? a : b));
    }
    final best = rankedValues.reduce((a, b) => a < b ? a : b);
    if (value <= best) return 1;
    return (best / value).clamp(0, 1).toDouble();
  }
}
