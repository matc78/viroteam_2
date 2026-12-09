import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_haptics.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_bench_player_tile.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_player_chip.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/match_lineup.dart';
import 'package:viro_team_v2/services/lineup/lineup_logic.dart';
import 'package:viro_team_v2/widgets/common/viro_empty_error_state.dart';

/// Infos d’un convoqué sur le banc.
class LineupBenchPlayer {
  const LineupBenchPlayer({
    required this.memberId,
    required this.initials,
    required this.fullName,
    required this.status,
  });

  final String memberId;
  final String initials;
  final String fullName;
  final LineupPlayerStatus status;
}

/// Banc « Disponibles » : liste des convoqués non placés + cible de retrait.
class LineupBench extends StatelessWidget {
  const LineupBench({
    super.key,
    required this.event,
    required this.slots,
    required this.players,
    required this.selectedId,
    required this.onTapPlayer,
    required this.onDropToBench,
  });

  final ClubEvent event;
  final LineupSlots slots;
  final Map<String, LineupBenchPlayer> players;
  final String? selectedId;
  final ValueChanged<String> onTapPlayer;
  final ValueChanged<String> onDropToBench;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final benchIds = lineupBenchIds(event, slots);
    final items = [
      for (final id in benchIds)
        players[id] ??
            LineupBenchPlayer(
              memberId: id,
              initials: AppCopy.lineup.unknownMemberInitial,
              fullName: AppCopy.lineup.unknownMemberInitial,
              status: lineupPlayerStatus(event, id),
            ),
    ];

    return DragTarget<String>(
      onWillAcceptWithDetails: (details) {
        // Déjà au banc : pas de dépôt (ni haptique, ni dirty).
        return slots.memberIds.contains(details.data);
      },
      onAcceptWithDetails: (details) {
        ViroHaptics.selection();
        onDropToBench(details.data);
      },
      builder: (context, candidate, _) {
        return Container(
          decoration: BoxDecoration(
            color: candidate.isNotEmpty
                ? palette.accent.withValues(alpha: 0.08)
                : palette.surfaceCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: candidate.isNotEmpty
                  ? palette.accent
                  : palette.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  ViroSpacing.md,
                  ViroSpacing.sm,
                  ViroSpacing.md,
                  ViroSpacing.xs,
                ),
                child: Text(
                  AppCopy.lineup.benchTitle,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: palette.brandText,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              // Banc vide alors que des joueurs sont placés : tous jouent.
              if (items.isEmpty && slots.memberIds.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    ViroSpacing.md,
                    0,
                    ViroSpacing.md,
                    ViroSpacing.md,
                  ),
                  child: Text(
                    AppCopy.lineup.benchAllPlaced,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: palette.textSecondary,
                        ),
                  ),
                )
              else if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: ViroSpacing.md),
                  child: ViroEmptyState(
                    icon: ViroIcons.users,
                    message: AppCopy.lineup.benchEmpty,
                    hint: AppCopy.lineup.benchEmptyHint,
                  ),
                )
              else
                for (final player in items)
                  LineupBenchPlayerTile(
                    memberId: player.memberId,
                    initials: player.initials,
                    fullName: player.fullName,
                    status: player.status,
                    selected: selectedId == player.memberId,
                    onTap: () => onTapPlayer(player.memberId),
                    feedback: LineupPlayerChip(
                      initials: player.initials,
                      status: player.status,
                      compact: true,
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }
}
