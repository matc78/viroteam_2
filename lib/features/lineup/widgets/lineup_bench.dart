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
import 'package:viro_team_v2/widgets/common/viro_pressable.dart';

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

/// Hauteur d’une case de la grille (avatar + nom).
const double _benchCellHeight = 52;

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
    this.onBenchSelected,
    this.scrollable = false,
    this.onClose,
    this.onDragStarted,
    this.onSwapWithStarter,
  });

  final ClubEvent event;
  final LineupSlots slots;
  final Map<String, LineupBenchPlayer> players;
  final String? selectedId;
  final ValueChanged<String> onTapPlayer;
  final ValueChanged<String> onDropToBench;

  /// Remet le titulaire sélectionné au banc ; bouton affiché seulement quand
  /// [selectedId] est sur le terrain.
  final VoidCallback? onBenchSelected;

  /// Si `true`, la grille défile en interne quand elle dépasse la hauteur
  /// disponible ; le banc garde sinon la hauteur de son contenu.
  final bool scrollable;

  /// Referme le tiroir du banc (bouton fermer dans l'en-tête), `null` = banc
  /// affiché sous le terrain.
  final VoidCallback? onClose;

  /// Début du glisser d'un remplaçant.
  final VoidCallback? onDragStarted;

  /// Titulaire [starterId] déposé sur le remplaçant [benchMemberId] :
  /// échange (le remplaçant prend sa place).
  final void Function(String benchMemberId, String starterId)?
  onSwapWithStarter;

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
        final textTheme = Theme.of(context).textTheme;
        // Hauteur fixe (cible tactile) : le bouton « Au banc » apparaît
        // sans faire sauter la grille.
        final header = Padding(
          padding: const EdgeInsets.fromLTRB(
            ViroSpacing.md,
            0,
            ViroSpacing.xs,
            0,
          ),
          child: SizedBox(
            height: ViroSpacing.minTouchTarget,
            child: Row(
              children: [
                Text(
                  AppCopy.lineup.benchTitle,
                  style: textTheme.titleSmall?.copyWith(
                    color: palette.brandText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (items.isNotEmpty) ...[
                  const SizedBox(width: ViroSpacing.xs),
                  Text(
                    '${items.length}',
                    style: textTheme.titleSmall?.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                ],
                const Spacer(),
                if (onBenchSelected != null &&
                    selectedId != null &&
                    slots.memberIds.contains(selectedId))
                  TextButton.icon(
                    onPressed: onBenchSelected,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                        horizontal: ViroSpacing.sm,
                      ),
                    ),
                    icon: ViroIcon(ViroIcons.arrowDown, size: 16),
                    label: Text(AppCopy.lineup.benchSelectedAction),
                  ),
                if (onClose != null)
                  ViroPressable(
                    onTap: onClose,
                    label: AppCopy.lineup.benchCloseTooltip,
                    floating: false,
                    child: SizedBox.square(
                      dimension: ViroSpacing.minTouchTarget,
                      child: Center(
                        child: ViroIcon(
                          ViroIcons.chevronDown,
                          color: palette.textSecondary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );

        // Banc vide alors que des joueurs sont placés : tous jouent.
        final Widget body;
        if (items.isEmpty && slots.memberIds.isNotEmpty) {
          body = Padding(
            padding: const EdgeInsets.fromLTRB(
              ViroSpacing.md,
              0,
              ViroSpacing.md,
              ViroSpacing.md,
            ),
            child: Text(
              AppCopy.lineup.benchAllPlaced,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: palette.textSecondary),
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
            Widget tile(bool highlighted) => LineupBenchPlayerTile(
              memberId: player.memberId,
              initials: player.initials,
              firstName: player.firstName,
              lastName: player.lastName,
              fullName: player.fullName,
              status: player.status,
              selected: selectedId == player.memberId,
              onTap: () => onTapPlayer(player.memberId),
              onDragStarted: onDragStarted,
              highlighted: highlighted,
            );
            final swap = onSwapWithStarter;
            if (swap == null || player.status == LineupPlayerStatus.absent) {
              return tile(false);
            }
            // Un titulaire déposé sur un remplaçant : échange.
            return DragTarget<String>(
              onWillAcceptWithDetails: (details) =>
                  slots.memberIds.contains(details.data),
              onAcceptWithDetails: (details) {
                ViroHaptics.selection();
                swap(player.memberId, details.data);
              },
              builder: (context, candidate, _) => tile(candidate.isNotEmpty),
            );
          }

          final grid = GridView.builder(
            padding: const EdgeInsets.fromLTRB(
              ViroSpacing.sm,
              0,
              ViroSpacing.sm,
              ViroSpacing.sm,
            ),
            shrinkWrap: true,
            physics: scrollable ? null : const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisExtent: _benchCellHeight,
              crossAxisSpacing: ViroSpacing.sm,
              mainAxisSpacing: ViroSpacing.sm,
            ),
            itemCount: items.length,
            itemBuilder: (context, index) => tileAt(index),
          );

          body = scrollable ? Flexible(child: grid) : grid;
        }

        return Container(
          decoration: BoxDecoration(
            color: candidate.isNotEmpty
                ? palette.accent.withValues(alpha: 0.08)
                : palette.surfaceCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: candidate.isNotEmpty ? palette.accent : palette.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [header, body],
          ),
        );
      },
    );
  }
}
