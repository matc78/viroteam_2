import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/utils/locker_trophy_display.dart';
import 'package:viro_team_v2/features/club/utils/locker_view.dart';
import 'package:viro_team_v2/widgets/common/viro_pressable.dart';
import 'package:viro_team_v2/widgets/lists/locker_ranking_list_tile.dart';

/// Classement complet d'un trophée du vestiaire, en feuille glissable :
/// titre, ce qu'il mesure et le périmètre, puis une ligne par personne
/// (classés d'abord, non classés en fin), ma ligne surlignée.
class LockerRankingSheet extends StatelessWidget {
  const LockerRankingSheet({
    super.key,
    required this.trophy,
    required this.scopeLabel,
    required this.scrollController,
  });

  final LockerTrophy trophy;

  /// Périmètre affiché sous le titre (« Seniors M », « Club »).
  final String scopeLabel;
  final ScrollController scrollController;

  /// Ouvre le classement de [trophy] pour le périmètre [scopeLabel].
  static Future<void> show(
    BuildContext context, {
    required LockerTrophy trophy,
    required String scopeLabel,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        minChildSize: 0.4,
        maxChildSize: 0.92,
        builder: (_, scrollController) => LockerRankingSheet(
          trophy: trophy,
          scopeLabel: scopeLabel,
          scrollController: scrollController,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final rows = trophy.rows;
    final maxValue = rows
        .where((row) => row.rank != null)
        .fold<int>(0, (best, row) => row.value > best ? row.value : best);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            ViroSpacing.screenHorizontal,
            0,
            ViroSpacing.sm,
            ViroSpacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      LockerTrophyDisplay.title(trophy.key),
                      style: theme.titleLarge?.copyWith(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppCopy.clubLocker.rankingSubtitle(
                        LockerTrophyDisplay.subtitle(trophy.key),
                        scopeLabel,
                      ),
                      style: theme.bodyMedium?.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              ViroPressable(
                onTap: () => Navigator.of(context).pop(),
                floating: false,
                label: AppCopy.common.close,
                borderRadius: BorderRadius.circular(ViroSpacing.minTouchTarget),
                child: Container(
                  width: ViroSpacing.minTouchTarget,
                  height: ViroSpacing.minTouchTarget,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: palette.surfaceSubtle,
                    shape: BoxShape.circle,
                  ),
                  child: ViroIcon(
                    ViroIcons.close,
                    size: ViroSpacing.buttonIconSize,
                    color: palette.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(
              ViroSpacing.sm,
              0,
              ViroSpacing.sm,
              ViroSpacing.xl,
            ),
            itemCount: rows.length,
            itemBuilder: (_, index) => LockerRankingListTile(
              rank: rows[index].rank,
              name: rows[index].name,
              photoUrl: rows[index].photoUrl,
              isMe: rows[index].isMe,
              valueLabel: LockerTrophyDisplay.value(
                trophy.key,
                rows[index].value,
              ),
              barFraction: LockerTrophyDisplay.barFraction(
                rows[index].value,
                maxValue,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
