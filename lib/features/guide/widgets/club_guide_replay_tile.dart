import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/providers/club_access_providers.dart';
import 'package:viro_team_v2/features/guide/providers/club_guide_controller.dart';
import 'package:viro_team_v2/widgets/common/viro_card.dart';

/// Ligne « Rejouer le guide » (admins seulement) : relance le guide de
/// lancement du club [clubId].
class ClubGuideReplayTile extends ConsumerWidget {
  const ClubGuideReplayTile({super.key, required this.clubId});

  final String clubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(clubAccessProvider(clubId)).isAdmin) {
      return const SizedBox.shrink();
    }
    final palette = context.viroPalette;
    return ViroCard(
      child: ListTile(
        leading: ViroIcon(
          ViroIcons.guide,
          color: palette.readableAccent(palette.accent),
        ),
        title: Text(
          AppCopy.guide.replayGuide,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(AppCopy.guide.replayGuideSubtitle),
        trailing: ViroIcon(ViroIcons.chevronRight, color: palette.textMuted),
        onTap: () => unawaited(
          ref
              .read(clubGuideControllerProvider.notifier)
              .start(clubId: clubId, replay: true),
        ),
      ),
    );
  }
}
