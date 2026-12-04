import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:viro_team_v2/config/feature_flags.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/training/providers/training_providers.dart';
import 'package:viro_team_v2/widgets/common/viro_count_badge.dart';

/// Icône « Feedback » de l'app bar de la home (à côté de la coupe) : compteur
/// à gauche = retours à faire (coach), à droite = retours reçus pas encore
/// lus ([ViroCountBadge], bleu comme tous les non-lus). Ouvre la page
/// Feedback sur la partie concernée.
/// Invisible si le compte ne gère ni ne reçoit de retours.
class HomeFeedbackButton extends ConsumerWidget {
  const HomeFeedbackButton({super.key});

  /// Débord des pastilles au-dessus et sur les côtés de l'icône.
  static const double _badgeOverflowTop = -5;
  static const double _badgeOverflowSide = -7;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!FeatureFlags.trainingFeedbackLive) return const SizedBox.shrink();
    final visible =
        ref.watch(trainingFeedbackCanManageProvider) ||
        ref.watch(trainingFeedbackCanReceiveProvider);
    if (!visible) return const SizedBox.shrink();
    final unseen = ref.watch(unseenTrainingFeedbackCountProvider);
    final pending = ref.watch(pendingTrainingFeedbackTotalProvider);
    final palette = context.viroPalette;
    final tab = unseen > 0
        ? TrainingFeedbackHubTab.mine
        : pending > 0
        ? TrainingFeedbackHubTab.manage
        : null;

    return IconButton(
      tooltip: AppCopy.training.hubButtonTooltip(
        unseen: unseen,
        pending: pending,
      ),
      onPressed: () =>
          context.push(AppRoutes.trainingFeedbackHubPath(tab: tab)),
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          ViroIcon(
            ViroIcons.feedback,
            shadows: palette.neonGlow(palette.accent),
          ),
          // À gauche : retours à faire (coach).
          if (pending > 0)
            Positioned(
              top: _badgeOverflowTop,
              left: _badgeOverflowSide,
              child: ExcludeSemantics(child: ViroCountBadge(count: pending)),
            ),
          // À droite : retours reçus pas encore lus.
          if (unseen > 0)
            Positioned(
              top: _badgeOverflowTop,
              right: _badgeOverflowSide,
              child: ExcludeSemantics(child: ViroCountBadge(count: unseen)),
            ),
        ],
      ),
    );
  }
}
