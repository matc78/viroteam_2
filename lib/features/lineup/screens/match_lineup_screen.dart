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
import 'package:viro_team_v2/models/club_event.dart';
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final validatedAsync = ref.watch(matchValidatedLineupProvider(_args));
    // Attendre la 1ʳᵉ valeur de watchMatch avant d’afficher l’UI interactive
    // (évite la course placement vs init).
    if (!validatedAsync.hasValue) {
      if (validatedAsync.hasError) {
        return ViroErrorState(
          message: AppCopy.lineup.loadError,
          onRetry: () => ref.invalidate(matchValidatedLineupProvider(_args)),
        );
      }
      return const Center(child: ViroLogoLoader());
    }

    final palette = context.viroPalette;
    final copy = AppCopy.lineup;
    final lineupState = ref.watch(matchLineupControllerProvider(_args));
    final controller = ref.read(matchLineupControllerProvider(_args).notifier);
    final view = ref.watch(matchLineupViewProvider(_args));

    final filled = lineupState.slots.filledCount;
    final hasLibero = lineupState.slots.liberoId != null;

    // Terrain compact en haut, banc « Disponibles » prend le reste.
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              ViroSpacing.md,
              ViroSpacing.md,
              ViroSpacing.md,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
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
                      count: view.savedCount,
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
                const SizedBox(height: ViroSpacing.sm),
                LineupCourt(
                  slots: lineupState.slots,
                  players: view.courtPlayers,
                  selectedId: lineupState.selectedId,
                  onTapSpot: controller.tapSpot,
                  onTapPlayer: controller.tapPlayer,
                  onDrop: controller.drop,
                ),
                const SizedBox(height: ViroSpacing.sm),
                Expanded(
                  child: LineupBench(
                    event: event,
                    slots: lineupState.slots,
                    players: view.benchPlayers,
                    selectedId: lineupState.selectedId,
                    onTapPlayer: controller.tapPlayer,
                    expand: true,
                    onDropToBench: (memberId) {
                      controller.drop(memberId, const BenchSpot());
                    },
                  ),
                ),
              ],
            ),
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
              onPressed: lineupState.validating
                  ? null
                  : () => _validate(context, controller),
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
    await LineupSaveSheet.show(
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

/// Bouton icône « Compos enregistrées » avec compteur en pastille.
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
    final label = AppCopy.lineup.savedLineupsAction;
    return ViroPressable(
      onTap: onPressed,
      label: count > 0 ? '$label, $count' : label,
      floating: false,
      child: SizedBox.square(
        dimension: ViroSpacing.minTouchTarget,
        child: Center(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              ViroIcon(ViroIcons.lineupSaved, color: palette.accent),
              if (count > 0)
                Positioned(
                  top: -6,
                  right: -8,
                  child: ExcludeSemantics(
                    child: ViroCountBadge(count: count),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
