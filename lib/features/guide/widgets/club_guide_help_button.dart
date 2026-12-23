import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/guide/providers/club_guide_controller.dart';
import 'package:viro_team_v2/features/guide/providers/club_guide_providers.dart';
import 'package:viro_team_v2/features/manual/providers/manual_providers.dart';
import 'package:viro_team_v2/providers/app_releases_provider.dart';
import 'package:viro_team_v2/widgets/common/viro_card.dart';
import 'package:viro_team_v2/widgets/common/viro_new_dot.dart';

/// « ? » de la barre de l'accueil, pour les admins et les coachs : ouvre
/// l'aide (mode d'emploi de tous ses clubs, et guide de lancement à rejouer
/// s'il est admin quelque part). Pastille tant que les nouveautés de la
/// dernière version n'ont pas été vues. Rien pour les autres comptes.
class ClubGuideHelpButton extends ConsumerWidget {
  const ClubGuideHelpButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(canOpenManualProvider)) return const SizedBox.shrink();
    final palette = context.viroPalette;
    return IconButton(
      tooltip: AppCopy.guide.helpTooltip,
      icon: ViroNewDot(
        visible: ref.watch(hasUnseenReleaseProvider),
        overhang: ViroNewDot.iconOverhang,
        child: ViroIcon(
          ViroIcons.help,
          shadows: palette.neonGlow(palette.accent),
        ),
      ),
      onPressed: () => unawaited(_showHelpSheet(context)),
    );
  }

  Future<void> _showHelpSheet(BuildContext context) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => const _ClubGuideHelpSheet(),
      );
}

class _ClubGuideHelpSheet extends ConsumerWidget {
  const _ClubGuideHelpSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.viroPalette;
    final copy = AppCopy.guide;
    final guideClubId = ref.watch(clubGuideHelpClubIdProvider);
    return SafeArea(
      child: SingleChildScrollView(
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
            _HelpCard(
              icon: ViroIcons.library,
              title: AppCopy.manual.title,
              subtitle: AppCopy.manual.entrySubtitle,
              hasNews: ref.watch(hasUnseenReleaseProvider),
              onTap: () {
                final router = GoRouter.of(context);
                Navigator.of(context).pop();
                unawaited(router.push(AppRoutes.manual));
              },
            ),
            if (guideClubId != null)
              _HelpCard(
                icon: ViroIcons.guide,
                title: copy.replayGuide,
                subtitle: copy.replayGuideSubtitle,
                onTap: () {
                  Navigator.of(context).pop();
                  unawaited(
                    ref
                        .read(clubGuideControllerProvider.notifier)
                        .start(clubId: guideClubId, replay: true),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// Choix de la feuille d'aide.
class _HelpCard extends StatelessWidget {
  const _HelpCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.hasNews = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  /// Pastille « du nouveau » sur la carte.
  final bool hasNews;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    return ViroNewDot(
      visible: hasNews,
      child: ViroCard(
        child: ListTile(
          leading: ViroIcon(
            icon,
            color: palette.readableAccent(palette.accent),
          ),
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(subtitle),
          trailing: ViroIcon(ViroIcons.chevronRight, color: palette.textMuted),
          onTap: onTap,
        ),
      ),
    );
  }
}
