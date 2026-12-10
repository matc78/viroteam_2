import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_haptics.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_bench_player_tile.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/match_lineup.dart';
import 'package:viro_team_v2/services/lineup/lineup_logic.dart';
import 'package:viro_team_v2/widgets/common/viro_empty_error_state.dart';

/// Infos d’un convoqué sur le banc.
class LineupBenchPlayer {
  const LineupBenchPlayer({
    required this.memberId,
    required this.initials,
    required this.firstName,
    required this.lastName,
    required this.fullName,
    required this.status,
  });

  final String memberId;
  final String initials;

  /// Prénom pour le libellé dense.
  final String firstName;

  /// Nom de famille (peut être vide).
  final String lastName;

  /// Nom complet (accessibilité).
  final String fullName;
  final LineupPlayerStatus status;
}

/// Ratio largeur/hauteur d’une case de la grille (avatar + nom).
const double _benchCellAspectRatio = 3.4;

/// Banc « Disponibles » : grille 2 colonnes + cible de retrait.
class LineupBench extends StatelessWidget {
  const LineupBench({
    super.key,
    required this.event,
    required this.slots,
    required this.players,
    required this.selectedId,
    required this.onTapPlayer,
    required this.onDropToBench,
    this.expand = false,
  });

  final ClubEvent event;
  final LineupSlots slots;
  final Map<String, LineupBenchPlayer> players;
  final String? selectedId;
  final ValueChanged<String> onTapPlayer;
  final ValueChanged<String> onDropToBench;

  /// Si `true`, occupe la hauteur parent et fait défiler la grille en interne.
  final bool expand;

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
              firstName: AppCopy.lineup.unknownMemberInitial,
              lastName: '',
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
        final header = Padding(
          padding: const EdgeInsets.fromLTRB(
            ViroSpacing.sm,
            ViroSpacing.xs,
            ViroSpacing.sm,
            ViroSpacing.xs,
          ),
          child: Text(
            AppCopy.lineup.benchTitle,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: palette.brandText,
                  fontWeight: FontWeight.w700,
                ),
          ),
        );

        // Banc vide alors que des joueurs sont placés : tous jouent.
        final Widget body;
        if (items.isEmpty && slots.memberIds.isNotEmpty) {
          body = Padding(
            padding: const EdgeInsets.fromLTRB(
              ViroSpacing.sm,
              0,
              ViroSpacing.sm,
              ViroSpacing.sm,
            ),
            child: Text(
              AppCopy.lineup.benchAllPlaced,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: palette.textSecondary,
                  ),
            ),
          );
        } else if (items.isEmpty) {
          body = Padding(
            padding: const EdgeInsets.only(bottom: ViroSpacing.sm),
            child: ViroEmptyState(
              icon: ViroIcons.users,
              message: AppCopy.lineup.benchEmpty,
              hint: AppCopy.lineup.benchEmptyHint,
            ),
          );
        } else {
          Widget tileAt(int index) {
            final player = items[index];
            return LineupBenchPlayerTile(
              memberId: player.memberId,
              initials: player.initials,
              firstName: player.firstName,
              lastName: player.lastName,
              fullName: player.fullName,
              status: player.status,
              selected: selectedId == player.memberId,
              onTap: () => onTapPlayer(player.memberId),
            );
          }

          final grid = GridView.builder(
            padding: const EdgeInsets.fromLTRB(
              ViroSpacing.xs,
              0,
              ViroSpacing.xs,
              ViroSpacing.xs,
            ),
            shrinkWrap: !expand,
            physics: expand
                ? null
                : const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: _benchCellAspectRatio,
              crossAxisSpacing: ViroSpacing.xs,
              mainAxisSpacing: ViroSpacing.xs,
            ),
            itemCount: items.length,
            itemBuilder: (context, index) => tileAt(index),
          );

          body = expand ? Expanded(child: grid) : grid;
        }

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
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            children: [header, body],
          ),
        );
      },
    );
  }
}
