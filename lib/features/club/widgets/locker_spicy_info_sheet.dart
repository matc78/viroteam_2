import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/utils/locker_trophy_display.dart';
import 'package:viro_team_v2/features/club/utils/locker_view.dart';

/// Explication des trophées piquants : les trois trophées concernés (fantôme,
/// retardataire, roi du banc) et quand le réglage prend effet.
class LockerSpicyInfoSheet extends StatelessWidget {
  const LockerSpicyInfoSheet({super.key});

  /// Ouvre la feuille d'explication.
  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const LockerSpicyInfoSheet(),
  );

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final copy = AppCopy.clubLocker;
    final trophies = [
      (LockerTrophyKey.absences, copy.absencesInfo),
      (LockerTrophyKey.slowest, copy.slowestInfo),
      (LockerTrophyKey.bench, copy.benchInfo),
    ];

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(ViroSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              copy.spicyToggleTitle,
              style: theme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: palette.brandText,
              ),
            ),
            const SizedBox(height: ViroSpacing.sm),
            Text(
              copy.spicyInfoIntro,
              style: theme.bodyMedium?.copyWith(color: palette.textSecondary),
            ),
            for (final (key, info) in trophies) ...[
              const SizedBox(height: ViroSpacing.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ViroIcon(
                    LockerTrophyDisplay.icon(key),
                    color: LockerTrophyDisplay.softForeground(
                      LockerTrophyDisplay.tone(key),
                      palette,
                    ),
                  ),
                  const SizedBox(width: ViroSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          LockerTrophyDisplay.title(key),
                          style: theme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: palette.textPrimary,
                          ),
                        ),
                        Text(
                          info,
                          style: theme.bodySmall?.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: ViroSpacing.md),
            Text(
              copy.spicyInfoTiming,
              style: theme.bodySmall?.copyWith(color: palette.textMuted),
            ),
            const SizedBox(height: ViroSpacing.lg),
            SizedBox(
              height: ViroSpacing.buttonHeightMedium,
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(copy.spicyInfoClose),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
