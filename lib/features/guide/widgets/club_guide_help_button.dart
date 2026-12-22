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

/// « ? » de la barre de l'accueil, pour les admins : ouvre l'aide (rejouer
/// le guide de lancement du club visé). Rien pour les autres comptes.
class ClubGuideHelpButton extends ConsumerWidget {
  const ClubGuideHelpButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clubId = ref.watch(clubGuideHelpClubIdProvider);
    if (clubId == null) return const SizedBox.shrink();
    final palette = context.viroPalette;
    return IconButton(
      tooltip: AppCopy.guide.helpTooltip,
      icon: ViroIcon(ViroIcons.help, shadows: palette.neonGlow(palette.accent)),
      onPressed: () => unawaited(_showHelpSheet(context, clubId)),
    );
  }

  Future<void> _showHelpSheet(BuildContext context, String clubId) =>
      showModalBottomSheet<void>(
        context: context,
        builder: (_) => _ClubGuideHelpSheet(clubId: clubId),
      );
}

class _ClubGuideHelpSheet extends ConsumerWidget {
  const _ClubGuideHelpSheet({required this.clubId});

  final String clubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.viroPalette;
    final copy = AppCopy.guide;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(ViroSpacing.screenHorizontal),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              copy.helpTitle,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: palette.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: ViroSpacing.md),
            ViroCard(
              child: ListTile(
                leading: ViroIcon(
                  ViroIcons.guide,
                  color: palette.readableAccent(palette.accent),
                ),
                title: Text(
                  copy.replayGuide,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(copy.replayGuideSubtitle),
                trailing: ViroIcon(
                  ViroIcons.chevronRight,
                  color: palette.textMuted,
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  unawaited(
                    ref
                        .read(clubGuideControllerProvider.notifier)
                        .start(clubId: clubId, replay: true),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
