import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/guide/providers/club_guide_controller.dart';
import 'package:viro_team_v2/features/guide/providers/club_guide_providers.dart';
import 'package:viro_team_v2/widgets/common/viro_card.dart';

/// Carte de l'accueil : proposition du guide de lancement (club sans équipe)
/// ou rappel d'un guide inachevé. Rien si aucune cible.
class ClubGuideHomeCard extends ConsumerWidget {
  const ClubGuideHomeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final target = ref.watch(clubGuideHomeTargetProvider);
    if (target == null) return const SizedBox.shrink();
    final palette = context.viroPalette;
    final textTheme = Theme.of(context).textTheme;
    final copy = AppCopy.guide;
    final controller = ref.read(clubGuideControllerProvider.notifier);
    final clubId = target.clubId;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        ViroSpacing.screenHorizontal,
        0,
        ViroSpacing.screenHorizontal,
        ViroSpacing.md,
      ),
      child: ViroCard(
        accentColor: palette.accent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ViroIcon(
                  ViroIcons.guide,
                  color: palette.readableAccent(palette.accent),
                ),
                const SizedBox(width: ViroSpacing.sm),
                Expanded(
                  child: Text(
                    target.isOffer ? copy.offerTitle : copy.reminderTitle,
                    style: textTheme.titleMedium?.copyWith(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: ViroSpacing.xs),
            Text(
              target.isOffer ? copy.offerBody : copy.reminderBody,
              style: textTheme.bodyMedium?.copyWith(
                color: palette.textSecondary,
              ),
            ),
            const SizedBox(height: ViroSpacing.md),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => unawaited(
                      target.isOffer
                          ? controller.later(clubId)
                          : controller.dismiss(clubId),
                    ),
                    child: Text(
                      target.isOffer ? copy.offerLater : copy.reminderDismiss,
                    ),
                  ),
                ),
                const SizedBox(width: ViroSpacing.sm),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => unawaited(
                      controller.start(clubId: clubId, replay: false),
                    ),
                    child: Text(
                      target.isOffer ? copy.offerStart : copy.reminderResume,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
