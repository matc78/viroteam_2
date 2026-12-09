import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/lineup/providers/match_lineup_providers.dart';
import 'package:viro_team_v2/features/members/providers/member_providers.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/club_member.dart';
import 'package:viro_team_v2/models/match_lineup.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/services/lineup/lineup_logic.dart';
import 'package:viro_team_v2/utils/viro_snackbar.dart';
import 'package:viro_team_v2/widgets/common/viro_avatar_stack.dart';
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

  /// Initiales + tons pour [lineup] (ordre terrain puis libéro).
  List<ViroAvatarStackItem> _avatars(
    SavedLineup lineup,
    Map<String, ClubMember> membersById,
  ) {
    final copy = AppCopy.lineup;
    final items = <ViroAvatarStackItem>[];
    for (final zone in lineupZoneDisplayOrder) {
      final memberId = lineup.slots.zones[zone];
      if (memberId == null) continue;
      items.add(
        _avatarItem(
          memberId: memberId,
          membersById: membersById,
          copy: copy,
        ),
      );
    }
    final liberoId = lineup.slots.liberoId;
    if (liberoId != null) {
      items.add(
        _avatarItem(
          memberId: liberoId,
          membersById: membersById,
          copy: copy,
          libero: true,
        ),
      );
    }
    return items;
  }

  ViroAvatarStackItem _avatarItem({
    required String memberId,
    required Map<String, ClubMember> membersById,
    required AppCopyLineup copy,
    bool libero = false,
  }) {
    final member = membersById[memberId];
    final status = lineupPlayerStatus(widget.event, memberId);
    final tone = switch (status) {
      LineupPlayerStatus.present =>
        libero ? ViroAvatarTone.libero : ViroAvatarTone.normal,
      LineupPlayerStatus.maybe || LineupPlayerStatus.unanswered =>
        ViroAvatarTone.unconfirmed,
      LineupPlayerStatus.absent => ViroAvatarTone.unavailable,
      LineupPlayerStatus.notConvoked => ViroAvatarTone.notConvoked,
    };
    return ViroAvatarStackItem(
      label: member?.initials ?? copy.unknownMemberInitial,
      tone: tone,
      separated: libero,
    );
  }

  Future<void> _delete(SavedLineup lineup) async {
    try {
      await ref.read(matchLineupServiceProvider).deleteSaved(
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
    final members =
        ref.watch(clubMembersProvider(widget.clubId)).value ?? const [];
    final membersById = {
      for (final member in members) member.memberId: member,
    };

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
                    itemCount: lineups.length,
                    itemBuilder: (context, index) {
                      final lineup = lineups[index];
                      return MatchLineupListTile(
                        lineup: lineup,
                        avatars: _avatars(lineup, membersById),
                        warnings: lineupWarnings(lineup.slots, widget.event),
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
