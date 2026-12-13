import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/config/viro_motion.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/lineup/providers/match_lineup_providers.dart';
import 'package:viro_team_v2/features/lineup/screens/match_lineup_actions.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_bench.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_coach_tabs.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_tab_switcher.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_bench_drawer_board.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_court.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_match_header.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_pitch.dart';
import 'package:viro_team_v2/services/lineup/lineup_formations.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_saved_sheet.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/match_lineup.dart';
import 'package:viro_team_v2/services/lineup/lineup_logic.dart';
import 'package:viro_team_v2/utils/date_format_fr.dart';
import 'package:viro_team_v2/utils/viro_snackbar.dart';
import 'package:viro_team_v2/widgets/common/viro_empty_error_state.dart';
import 'package:viro_team_v2/widgets/common/viro_logo_loader.dart';
import 'package:viro_team_v2/widgets/common/viro_scaffold.dart';

/// Écran de composition des titulaires d’un match (coach) : volley à zones,
/// ou terrain à formation pour le foot, le rugby, le hand et le basket.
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

/// Corps de l’écran une fois l’événement et l’équipe résolus : onglets des
/// coachs, ma compo éditable ou celle d’un collègue en lecture seule.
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
    final proposalsAsync = ref.watch(matchLineupProposalsProvider(_args));
    final sportAsync = ref.watch(matchLineupSportProvider(clubId));
    // Attendre la 1ʳᵉ valeur des propositions (et le sport du club) avant
    // d’afficher l’UI interactive (évite la course placement vs init).
    if (!proposalsAsync.hasValue || !sportAsync.hasValue) {
      if (proposalsAsync.hasError || sportAsync.hasError) {
        return ViroErrorState(
          message: AppCopy.lineup.loadError,
          onRetry: () => ref.invalidate(matchLineupProposalsProvider(_args)),
        );
      }
      return const Center(child: ViroLogoLoader());
    }

    final copy = AppCopy.lineup;
    final lineupState = ref.watch(matchLineupControllerProvider(_args));
    final controller = ref.read(matchLineupControllerProvider(_args).notifier);
    final view = ref.watch(matchLineupViewProvider(_args));
    final tabs = ref.watch(matchLineupCoachTabsProvider(_args));

    MatchLineupCoachTab? viewedTab;
    for (final tab in tabs) {
      if (!tab.isMe && tab.coachUid == lineupState.viewedCoachUid) {
        viewedTab = tab;
      }
    }
    MatchLineupCoachTab? myTab;
    for (final tab in tabs) {
      if (tab.isMe) myTab = tab;
    }
    final colleagueTab = viewedTab;
    final shownTabIndex = colleagueTab == null
        ? 0
        : tabs.indexOf(colleagueTab).clamp(0, tabs.length);
    final colleagueProposal = colleagueTab?.proposal;
    final isMine = colleagueTab == null;
    final shownSlots = isMine
        ? lineupState.slots
        : (colleagueProposal?.slots ?? LineupSlots.empty);
    final mySubmitted = myTab?.proposal != null;
    // Sport non géré (garde-fou : la fiche match n'ouvre pas l'écran) :
    // terrain de volley historique.
    final sport = sportAsync.requireValue ?? LineupSport.volleyball;
    // `null` au volley (zones + libéro) ; sinon formation de la compo
    // affichée, ou celle par défaut.
    final formation = resolveLineupFormation(sport, shownSlots.formationId);

    final filled = shownSlots.filledCount;
    final hasLibero = shownSlots.liberoId != null;
    final submittedAt = colleagueProposal?.submittedAt;
    final String? subline = isMine
        ? (lineupState.sourceLineupName == null
              ? null
              : copy.basedOn(lineupState.sourceLineupName!))
        : (submittedAt == null
              ? null
              : copy.submittedOn(formatDayMonthAtTime(submittedAt)));

    // En-tête (match + actions), onglets des coachs, terrain pleine largeur,
    // puis banc (mon onglet seulement) qui épouse son contenu.
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              ViroSpacing.md,
              ViroSpacing.sm,
              ViroSpacing.md,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LineupMatchHeader(
                  event: event,
                  filled: filled,
                  hasLibero: hasLibero,
                  totalSlots: formation?.slotCount ?? 6,
                  showFilledBadge: isMine || colleagueProposal != null,
                  actionsEnabled: isMine,
                  clearEnabled: !lineupState.slots.isEmpty,
                  savedCount: view.savedCount,
                  subline: subline,
                  reserveSubline: tabs.length > 1,
                  onClear: () => clearLineup(context, ref, controller),
                  onSave: () => saveLineupWithName(context, controller, lineupState),
                  onOpenSaved: () => LineupSavedSheet.show(
                    context: context,
                    clubId: clubId,
                    teamId: teamId,
                    event: event,
                    onLoad: (lineup) {
                      final emptied = controller.load(lineup, event);
                      ViroSnackBar.show(context, copy.emptiedMessage(emptied));
                    },
                  ),
                ),
                if (tabs.length > 1) ...[
                  const SizedBox(height: ViroSpacing.sm),
                  LineupCoachTabs(
                    tabs: tabs,
                    selectedCoachUid:
                        colleagueTab?.coachUid ?? myTab?.coachUid ?? '',
                    myDraftDirty: lineupState.dirty,
                    onSelect: (tab) =>
                        controller.showCoach(tab.coachUid, isMe: tab.isMe),
                  ),
                ],
                const SizedBox(height: ViroSpacing.md),
                Expanded(
                  child: LineupTabSwitcher(
                    index: shownTabIndex,
                    child: Column(
                      key: ValueKey(colleagueTab?.coachUid ?? ''),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!isMine && colleagueProposal == null)
                          Expanded(
                            child: ViroEmptyState(
                              icon: ViroIcons.lineupSaved,
                              message: copy.notSubmittedTitle,
                              hint: copy.notSubmittedHint(colleagueTab.label),
                            ),
                          )
                        else if (formation != null)
                          ..._formationContent(
                            context: context,
                            controller: controller,
                            lineupState: lineupState,
                            view: view,
                            formation: formation,
                            slots: shownSlots,
                            isMine: isMine,
                          )
                        else ...[
                          LineupCourt(
                            slots: shownSlots,
                            players: view.courtPlayers,
                            selectedId: isMine ? lineupState.selectedId : null,
                            readOnly: !isMine,
                            onTapSpot: controller.tapSpot,
                            onTapPlayer: controller.tapPlayer,
                            onDrop: controller.drop,
                          ),
                          if (isMine) ...[
                            const SizedBox(height: ViroSpacing.md),
                            Flexible(
                              child: _inlineBench(
                                controller: controller,
                                lineupState: lineupState,
                                view: view,
                              ),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        // Pas de bouton chez un collègue qui n'a rien soumis ; le bouton
        // change en fondu et sa place se replie en douceur.
        AnimatedSize(
          duration: ViroMotion.standard,
          curve: ViroMotion.enter,
          alignment: Alignment.topCenter,
          child: AnimatedSwitcher(
            duration: ViroMotion.standard,
            child: !isMine && colleagueProposal == null
                ? const SizedBox(width: double.infinity)
                : SafeArea(
                    key: ValueKey(isMine),
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        ViroSpacing.md,
                        ViroSpacing.sm,
                        ViroSpacing.md,
                        ViroSpacing.md,
                      ),
                      child: colleagueProposal == null
                          ? ElevatedButton(
                              onPressed:
                                  lineupState.submitting ||
                                      (mySubmitted && !lineupState.dirty)
                                  ? null
                                  : () => submitLineup(context, controller),
                              child: Text(
                                mySubmitted
                                    ? copy.resubmitAction
                                    : copy.submitAction,
                              ),
                            )
                          : ElevatedButton(
                              onPressed: () => adoptColleagueLineup(
                                context,
                                controller,
                                lineupState,
                                colleagueProposal,
                                event,
                              ),
                              child: Text(copy.adoptAction),
                            ),
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  /// Banc « Disponibles » affiché sous le terrain (volley, et formations
  /// jusqu'à 8 titulaires).
  Widget _inlineBench({
    required MatchLineupController controller,
    required MatchLineupState lineupState,
    required MatchLineupView view,
  }) {
    return LineupBench(
      event: event,
      slots: lineupState.slots,
      players: view.benchPlayers,
      selectedId: lineupState.selectedId,
      onTapPlayer: controller.tapPlayer,
      scrollable: true,
      onBenchSelected: controller.benchSelected,
      onDropToBench: (memberId) {
        controller.drop(memberId, const BenchSpot());
      },
      onSwapWithStarter: controller.swapWithStarter,
    );
  }

  /// Terrain d'un sport à formation : plein écran avec banc en tiroir
  /// au-delà de 8 titulaires (style FUT), sinon terrain + banc dessous.
  /// Chez un collègue : terrain seul, en lecture seule.
  List<Widget> _formationContent({
    required BuildContext context,
    required MatchLineupController controller,
    required MatchLineupState lineupState,
    required MatchLineupView view,
    required LineupFormation formation,
    required LineupSlots slots,
    required bool isMine,
  }) {
    if (!isMine) {
      return [
        Expanded(
          child: LineupPitch(
            formation: formation,
            slots: slots,
            players: view.courtPlayers,
            selectedId: null,
            readOnly: true,
            onTapSpot: controller.tapSpot,
            onTapPlayer: controller.tapPlayer,
            onDrop: controller.drop,
          ),
        ),
      ];
    }
    void pickFormation() =>
        pickLineupFormation(context, controller, formation);
    if (formation.usesBenchDrawer) {
      return [
        Expanded(
          child: LineupBenchDrawerBoard(
            event: event,
            formation: formation,
            slots: slots,
            courtPlayers: view.courtPlayers,
            benchPlayers: view.benchPlayers,
            selectedId: lineupState.selectedId,
            onTapSpot: controller.tapSpot,
            onTapPlayer: controller.tapPlayer,
            onDrop: controller.drop,
            onBenchSelected: controller.benchSelected,
            onSwapWithStarter: controller.swapWithStarter,
            onFormationTap: pickFormation,
          ),
        ),
      ];
    }
    return [
      Expanded(
        flex: 3,
        child: LineupPitch(
          formation: formation,
          slots: slots,
          players: view.courtPlayers,
          selectedId: lineupState.selectedId,
          onTapSpot: controller.tapSpot,
          onTapPlayer: controller.tapPlayer,
          onDrop: controller.drop,
          onFormationTap: pickFormation,
        ),
      ),
      const SizedBox(height: ViroSpacing.md),
      Flexible(
        flex: 2,
        child: _inlineBench(
          controller: controller,
          lineupState: lineupState,
          view: view,
        ),
      ),
    ];
  }
}
