import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/lineup/providers/match_lineup_providers.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/match_lineup.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/utils/viro_snackbar.dart';
import 'package:viro_team_v2/widgets/common/viro_empty_error_state.dart';
import 'package:viro_team_v2/widgets/common/viro_logo_loader.dart';
import 'package:viro_team_v2/widgets/lists/match_lineup_list_tile.dart';

/// Feuille listant les compos enregistrées de l’équipe.
class LineupSavedSheet extends ConsumerStatefulWidget {
  const LineupSavedSheet({
    super.key,
    required this.clubId,
    required this.teamId,
    required this.event,
    required this.onLoad,
    this.scrollController,
  });

  final String clubId;
  final String teamId;
  final ClubEvent event;

  /// Charge la compo choisie sur le match courant.
  final ValueChanged<SavedLineup> onLoad;

  /// Contrôleur de scroll fourni par [DraggableScrollableSheet].
  final ScrollController? scrollController;

  /// Ouvre la feuille.
  static Future<void> show({
    required BuildContext context,
    required String clubId,
    required String teamId,
    required ClubEvent event,
    required ValueChanged<SavedLineup> onLoad,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        builder: (context, scrollController) => LineupSavedSheet(
          clubId: clubId,
          teamId: teamId,
          event: event,
          onLoad: onLoad,
          scrollController: scrollController,
        ),
      ),
    );
  }

  @override
  ConsumerState<LineupSavedSheet> createState() => _LineupSavedSheetState();
}

class _LineupSavedSheetState extends ConsumerState<LineupSavedSheet> {
  String? _confirmingId;

  MatchLineupArgs get _args =>
      (clubId: widget.clubId, eventId: widget.event.id, teamId: widget.teamId);

  Future<void> _delete(SavedLineup lineup) async {
    try {
      await ref
          .read(matchLineupServiceProvider)
          .deleteSaved(
            clubId: widget.clubId,
            teamId: widget.teamId,
            lineupId: lineup.id,
          );
      if (mounted) setState(() => _confirmingId = null);
    } catch (_) {
      if (mounted) {
        ViroSnackBar.show(context, AppCopy.lineup.deleteFailed);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final copy = AppCopy.lineup;
    final savedAsync = ref.watch(
      savedLineupsProvider((clubId: widget.clubId, teamId: widget.teamId)),
    );
    final tiles = ref.watch(savedLineupTilesProvider(_args));

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          ViroSpacing.md,
          ViroSpacing.md,
          ViroSpacing.md,
          ViroSpacing.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              copy.savedSheetTitle,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: palette.brandText,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: ViroSpacing.md),
            Expanded(
              child: savedAsync.when(
                loading: () => const Center(child: ViroLogoLoader()),
                error: (_, _) => ViroErrorState(message: copy.loadError),
                data: (lineups) {
                  if (lineups.isEmpty) {
                    return ViroEmptyState(
                      icon: ViroIcons.lineupSaved,
                      message: copy.savedEmpty,
                      hint: copy.savedEmptyHint,
                    );
                  }
                  return ListView.builder(
                    controller: widget.scrollController,
                    itemCount: tiles.length,
                    itemBuilder: (context, index) {
                      final tile = tiles[index];
                      final lineup = tile.lineup;
                      return MatchLineupListTile(
                        lineup: lineup,
                        zoneAvatars: tile.zoneAvatars,
                        liberoAvatar: tile.liberoAvatar,
                        warnings: tile.warnings,
                        formation: tile.formation,
                        onLoad: () {
                          widget.onLoad(lineup);
                          Navigator.of(context).pop();
                        },
                        onDelete: () =>
                            setState(() => _confirmingId = lineup.id),
                        confirmingDelete: _confirmingId == lineup.id,
                        onCancelDelete: () =>
                            setState(() => _confirmingId = null),
                        onConfirmDelete: () => _delete(lineup),
                      );
                    },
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
