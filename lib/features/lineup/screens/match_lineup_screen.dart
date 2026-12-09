import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/lineup/providers/match_lineup_providers.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_bench.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_court.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_save_sheet.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_saved_sheet.dart';
import 'package:viro_team_v2/features/members/providers/member_providers.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/club_member.dart';
import 'package:viro_team_v2/services/lineup/lineup_logic.dart';
import 'package:viro_team_v2/services/lineup/match_lineup_service.dart';
import 'package:viro_team_v2/utils/date_format_fr.dart';
import 'package:viro_team_v2/utils/viro_snackbar.dart';
import 'package:viro_team_v2/widgets/common/viro_count_badge.dart';
import 'package:viro_team_v2/widgets/common/viro_empty_error_state.dart';
import 'package:viro_team_v2/widgets/common/viro_logo_loader.dart';
import 'package:viro_team_v2/widgets/common/viro_pressable.dart';
import 'package:viro_team_v2/widgets/common/viro_scaffold.dart';
import 'package:viro_team_v2/widgets/common/viro_status_badge.dart';

/// Écran de composition des titulaires d’un match de volley (coach).
class MatchLineupScreen extends ConsumerWidget {
  const MatchLineupScreen({
    super.key,
    required this.clubId,
    required this.eventId,
  });

  final String clubId;
  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const fallback = AppRoutes.home;
    final eventAsync = ref.watch(
      matchLineupEventProvider((clubId: clubId, eventId: eventId)),
    );

    return ViroScaffold(
      fallbackRoute: fallback,
      appBar: ViroAppBar(
        fallbackRoute: fallback,
        title: Text(AppCopy.lineup.title),
      ),
      body: eventAsync.when(
        loading: () => const Center(child: ViroLogoLoader()),
        error: (_, _) => ViroErrorState(message: AppCopy.lineup.loadError),
        data: (event) {
          if (event == null ||
              event.type != EventTypes.match ||
              event.teamIds.length != 1 ||
              event.allTeams) {
            return ViroErrorState(message: AppCopy.lineup.loadError);
          }
          final teamId = event.teamIds.single;
          return _MatchLineupBody(
            clubId: clubId,
            eventId: eventId,
            teamId: teamId,
            event: event,
          );
        },
      ),
    );
  }
}

/// Corps de l’écran une fois l’événement et l’équipe résolus.
class _MatchLineupBody extends ConsumerWidget {
  const _MatchLineupBody({
    required this.clubId,
    required this.eventId,
    required this.teamId,
    required this.event,
  });

  final String clubId;
  final String eventId;
  final String teamId;
  final ClubEvent event;

  MatchLineupArgs get _args =>
      (clubId: clubId, eventId: eventId, teamId: teamId);

  /// Initiales d’un membre (fiche inconnue → « ? »).
  String _initials(ClubMember? member) =>
      member?.initials ?? AppCopy.lineup.unknownMemberInitial;

  /// Ton / statut pour le terrain et le banc.
  LineupPlayerStatus _status(String memberId) =>
      lineupPlayerStatus(event, memberId);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.viroPalette;
    final copy = AppCopy.lineup;
    final lineupState = ref.watch(matchLineupControllerProvider(_args));
    final controller = ref.read(matchLineupControllerProvider(_args).notifier);
    final members =
        ref.watch(clubMembersProvider(clubId)).value ?? const [];
    final membersById = {
      for (final member in members) member.memberId: member,
    };
    final savedCount =
        ref
            .watch(savedLineupsProvider((clubId: clubId, teamId: teamId)))
            .value
            ?.length ??
        0;

    final courtPlayers = <String, LineupCourtPlayer>{
      for (final memberId in {
        ...lineupState.slots.memberIds,
        ...event.teamMemberIds,
      })
        memberId: LineupCourtPlayer(
          initials: _initials(membersById[memberId]),
          firstName: membersById[memberId]?.preferredFirstName ??
              copy.unknownMemberInitial,
          status: _status(memberId),
        ),
    };
    final benchPlayers = <String, LineupBenchPlayer>{
      for (final memberId in event.teamMemberIds)
        if (!event.excludedMemberIds.contains(memberId))
          memberId: LineupBenchPlayer(
            memberId: memberId,
            initials: _initials(membersById[memberId]),
            fullName: membersById[memberId]?.fullName.isNotEmpty == true
                ? membersById[memberId]!.fullName
                : copy.unknownMemberInitial,
            status: _status(memberId),
          ),
    };

    final filled = lineupState.slots.filledCount;
    final hasLibero = lineupState.slots.liberoId != null;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(ViroSpacing.md),
            children: [
              Text(
                event.title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: ViroSpacing.xs),
              Text(
                formatEventDate(event.date),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: palette.textSecondary,
                    ),
              ),
              const SizedBox(height: ViroSpacing.sm),
              Wrap(
                spacing: ViroSpacing.sm,
                runSpacing: ViroSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ViroStatusBadge(
                    label: copy.filledBadge(
                      filled: filled,
                      hasLibero: hasLibero,
                    ),
                    tone: filled == 6
                        ? ViroStatusTone.success
                        : ViroStatusTone.neutral,
                  ),
                  _SavedLineupsButton(
                    count: savedCount,
                    onPressed: () => LineupSavedSheet.show(
                      context: context,
                      clubId: clubId,
                      teamId: teamId,
                      event: event,
                      onLoad: (lineup) {
                        final emptied = controller.load(lineup, event);
                        ViroSnackBar.show(
                          context,
                          copy.emptiedMessage(emptied),
                        );
                      },
                    ),
                  ),
                  ViroPressable(
                    onTap: () => _save(context, controller, lineupState),
                    label: copy.saveTooltip,
                    floating: false,
                    child: SizedBox.square(
                      dimension: ViroSpacing.minTouchTarget,
                      child: Center(
                        child: ViroIcon(
                          ViroIcons.lineupSave,
                          color: palette.accent,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (lineupState.sourceLineupName != null) ...[
                const SizedBox(height: ViroSpacing.xs),
                Text(
                  copy.basedOn(lineupState.sourceLineupName!),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: palette.textSecondary,
                      ),
                ),
              ],
              const SizedBox(height: ViroSpacing.md),
              LineupCourt(
                slots: lineupState.slots,
                players: courtPlayers,
                selectedId: lineupState.selectedId,
                onTapSpot: controller.tapSpot,
                onTapPlayer: controller.tapPlayer,
                onDrop: controller.drop,
              ),
              const SizedBox(height: ViroSpacing.md),
              LineupBench(
                event: event,
                slots: lineupState.slots,
                players: benchPlayers,
                selectedId: lineupState.selectedId,
                onTapPlayer: controller.tapPlayer,
                onDropToBench: (memberId) {
                  controller.drop(memberId, const BenchSpot());
                },
              ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              ViroSpacing.md,
              ViroSpacing.sm,
              ViroSpacing.md,
              ViroSpacing.md,
            ),
            child: ElevatedButton(
              onPressed: () => _validate(context, controller),
              child: Text(copy.validateAction),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _save(
    BuildContext context,
    MatchLineupController controller,
    MatchLineupState lineupState,
  ) async {
    final result = await LineupSaveSheet.show(
      context: context,
      initialName: lineupState.sourceLineupName,
      onSave: (name) async {
        final saveResult = await controller.saveAs(name);
        if (!context.mounted) return;
        ViroSnackBar.show(
          context,
          saveResult == SaveLineupResult.created
              ? AppCopy.lineup.saveCreated
              : AppCopy.lineup.saveUpdated,
        );
      },
    );
    if (result != true && context.mounted) {
      // Fermeture sans succès : rien à signaler.
    }
  }

  Future<void> _validate(
    BuildContext context,
    MatchLineupController controller,
  ) async {
    try {
      await controller.validate();
      if (context.mounted) {
        ViroSnackBar.show(context, AppCopy.lineup.validateSuccess);
      }
    } catch (_) {
      if (context.mounted) {
        ViroSnackBar.show(context, AppCopy.lineup.validateFailed);
      }
    }
  }
}

/// Bouton « Compos enregistrées » avec compteur.
class _SavedLineupsButton extends StatelessWidget {
  const _SavedLineupsButton({
    required this.count,
    required this.onPressed,
  });

  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: ViroSpacing.sm),
        minimumSize: const Size(0, ViroSpacing.minTouchTarget),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ViroIcon(ViroIcons.lineupSaved, size: 16, color: palette.accent),
          const SizedBox(width: ViroSpacing.xs),
          Text(AppCopy.lineup.savedLineupsAction),
          if (count > 0) ...[
            const SizedBox(width: ViroSpacing.xs),
            ViroCountBadge(count: count),
          ],
        ],
      ),
    );
  }
}
