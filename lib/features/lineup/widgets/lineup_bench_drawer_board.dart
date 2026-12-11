import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_haptics.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_motion.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_bench.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_court.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_pitch.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/match_lineup.dart';
import 'package:viro_team_v2/services/lineup/lineup_formations.dart';
import 'package:viro_team_v2/services/lineup/lineup_logic.dart';
import 'package:viro_team_v2/widgets/common/viro_count_badge.dart';
import 'package:viro_team_v2/widgets/common/viro_pressable.dart';

/// Terrain plein écran (plus de 8 titulaires) avec le banc en tiroir.
///
/// - Le bouton « Banc » ouvre le tiroir des remplaçants.
/// - Sélectionner ou commencer à glisser un remplaçant referme le tiroir
///   pour le déposer sur un poste.
/// - Glisser un titulaire sur le bouton « Banc » ouvre le tiroir : le
///   déposer sur un remplaçant les échange, ailleurs dans le tiroir le
///   renvoie au banc.
class LineupBenchDrawerBoard extends StatefulWidget {
  const LineupBenchDrawerBoard({
    super.key,
    required this.event,
    required this.formation,
    required this.slots,
    required this.courtPlayers,
    required this.benchPlayers,
    required this.selectedId,
    required this.onTapSpot,
    required this.onTapPlayer,
    required this.onDrop,
    required this.onBenchSelected,
    required this.onSwapWithStarter,
    this.onFormationTap,
  });

  final ClubEvent event;
  final LineupFormation formation;
  final LineupSlots slots;
  final Map<String, LineupCourtPlayer> courtPlayers;
  final Map<String, LineupBenchPlayer> benchPlayers;
  final String? selectedId;
  final ValueChanged<LineupSpot> onTapSpot;
  final ValueChanged<String> onTapPlayer;
  final void Function(String memberId, LineupSpot spot) onDrop;
  final VoidCallback onBenchSelected;
  final void Function(String benchMemberId, String starterId) onSwapWithStarter;
  final VoidCallback? onFormationTap;

  /// Part de la hauteur du terrain couverte par le tiroir ouvert.
  static const double drawerHeightFactor = 0.62;

  /// Clé du tiroir (tests).
  static const Key drawerKey = ValueKey('lineup-bench-drawer');

  @override
  State<LineupBenchDrawerBoard> createState() => _LineupBenchDrawerBoardState();
}

class _LineupBenchDrawerBoardState extends State<LineupBenchDrawerBoard> {
  bool _open = false;

  bool _isOnPitch(String? memberId) =>
      memberId != null && widget.slots.memberIds.contains(memberId);

  @override
  void didUpdateWidget(covariant LineupBenchDrawerBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_open) return;
    final selectedId = widget.selectedId;
    final pickedSub =
        selectedId != null &&
        selectedId != oldWidget.selectedId &&
        !_isOnPitch(selectedId);
    // Remplaçant choisi (direction un poste) ou placement fait : on referme.
    if (pickedSub || widget.slots != oldWidget.slots) {
      _open = false;
    }
  }

  void _setOpen(bool open) {
    if (_open == open || !mounted) return;
    setState(() => _open = open);
  }

  @override
  Widget build(BuildContext context) {
    final benchCount = lineupBenchIds(widget.event, widget.slots).length;
    final selectedId = widget.selectedId;
    final hintPlayer = selectedId != null && !_isOnPitch(selectedId) && !_open
        ? widget.courtPlayers[selectedId]
        : null;

    return LayoutBuilder(
      builder: (context, constraints) {
        final drawerHeight =
            constraints.maxHeight * LineupBenchDrawerBoard.drawerHeightFactor;
        // ClipRect : le tiroir fermé est translaté hors du terrain, sans quoi
        // il dépasserait sous le bouton de soumission.
        return ClipRect(
          child: Stack(
            children: [
              Positioned.fill(
                child: LineupPitch(
                  formation: widget.formation,
                  slots: widget.slots,
                  players: widget.courtPlayers,
                  selectedId: selectedId,
                  onTapSpot: widget.onTapSpot,
                  onTapPlayer: widget.onTapPlayer,
                  onDrop: widget.onDrop,
                  onFormationTap: widget.onFormationTap,
                ),
              ),
              if (hintPlayer != null)
                Positioned(
                  top: ViroSpacing.sm,
                  right: ViroSpacing.sm,
                  child: _PlaceHint(
                    playerName: hintPlayer.firstName.isNotEmpty
                        ? hintPlayer.firstName
                        : hintPlayer.initials,
                    onCancel: () => widget.onTapPlayer(selectedId!),
                  ),
                ),
              Positioned(
                left: ViroSpacing.sm,
                bottom: ViroSpacing.sm,
                child: _BenchToggle(
                  count: benchCount,
                  isStarter: _isOnPitch,
                  onPressed: () => _setOpen(true),
                  onStarterHover: () {
                    // Pas de setState pendant la mise à jour du glisser.
                    WidgetsBinding.instance.addPostFrameCallback(
                      (_) => _setOpen(true),
                    );
                  },
                  onStarterDropped: (memberId) =>
                      widget.onDrop(memberId, const BenchSpot()),
                ),
              ),
              // Voile : un tap sur le terrain referme le tiroir.
              if (_open)
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _setOpen(false),
                    child: ColoredBox(
                      color: context.viroPalette.textPrimary.withValues(
                        alpha: 0.12,
                      ),
                    ),
                  ),
                ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: drawerHeight,
                // Toujours monté : un glisser commencé dans le tiroir survit
                // à sa fermeture.
                child: IgnorePointer(
                  ignoring: !_open,
                  child: AnimatedSlide(
                    key: LineupBenchDrawerBoard.drawerKey,
                    offset: _open ? Offset.zero : const Offset(0, 1.08),
                    duration: ViroMotion.standard,
                    curve: ViroMotion.enter,
                    child: ExcludeSemantics(
                      excluding: !_open,
                      child: Material(
                        color: Colors.transparent,
                        elevation: ViroMotion.elevationMenu,
                        borderRadius: BorderRadius.circular(16),
                        child: LineupBench(
                          event: widget.event,
                          slots: widget.slots,
                          players: widget.benchPlayers,
                          selectedId: selectedId,
                          onTapPlayer: widget.onTapPlayer,
                          scrollable: true,
                          onBenchSelected: widget.onBenchSelected,
                          onDropToBench: (memberId) =>
                              widget.onDrop(memberId, const BenchSpot()),
                          onClose: () => _setOpen(false),
                          onDragStarted: () => _setOpen(false),
                          onSwapWithStarter: widget.onSwapWithStarter,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Bouton flottant « Banc » (bas gauche du terrain) : ouvre le tiroir au
/// tap, ou quand un titulaire glissé le survole.
class _BenchToggle extends StatelessWidget {
  const _BenchToggle({
    required this.count,
    required this.isStarter,
    required this.onPressed,
    required this.onStarterHover,
    required this.onStarterDropped,
  });

  final int count;
  final bool Function(String memberId) isStarter;
  final VoidCallback onPressed;
  final VoidCallback onStarterHover;
  final ValueChanged<String> onStarterDropped;

  /// Clé du bouton (tests).
  static const Key buttonKey = ValueKey('lineup-bench-toggle');

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final textTheme = Theme.of(context).textTheme;
    final copy = AppCopy.lineup;

    return DragTarget<String>(
      onWillAcceptWithDetails: (details) {
        if (!isStarter(details.data)) return false;
        onStarterHover();
        return true;
      },
      onAcceptWithDetails: (details) {
        ViroHaptics.selection();
        onStarterDropped(details.data);
      },
      builder: (context, candidate, _) {
        final hovered = candidate.isNotEmpty;
        return ViroPressable(
          key: buttonKey,
          onTap: onPressed,
          label: copy.benchToggleSemantics(count),
          child: AnimatedContainer(
            duration: ViroMotion.fast,
            constraints: const BoxConstraints(
              minHeight: ViroSpacing.minTouchTarget,
            ),
            padding: const EdgeInsets.symmetric(horizontal: ViroSpacing.md),
            decoration: BoxDecoration(
              color: hovered ? palette.accentFill : palette.surfaceCard,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: hovered ? palette.accent : palette.border,
              ),
              boxShadow: ViroMotion.cardShadow(palette),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ViroIcon(
                  ViroIcons.users,
                  size: 18,
                  color: hovered ? palette.onAccent : palette.accent,
                ),
                const SizedBox(width: ViroSpacing.sm),
                Text(
                  copy.benchToggleLabel,
                  style: textTheme.titleSmall?.copyWith(
                    color: hovered ? palette.onAccent : palette.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (count > 0) ...[
                  const SizedBox(width: ViroSpacing.sm),
                  ExcludeSemantics(child: ViroCountBadge(count: count)),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Bandeau « Touche un poste pour placer X » quand un remplaçant est
/// sélectionné et le tiroir refermé.
class _PlaceHint extends StatelessWidget {
  const _PlaceHint({required this.playerName, required this.onCancel});

  final String playerName;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final textTheme = Theme.of(context).textTheme;
    final copy = AppCopy.lineup;
    return Container(
      constraints: const BoxConstraints(maxWidth: 220),
      padding: const EdgeInsets.only(left: ViroSpacing.md),
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.accent),
        boxShadow: ViroMotion.cardShadow(palette),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Semantics(
              liveRegion: true,
              child: Text(
                copy.placeHint(playerName),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(
                  color: palette.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          ViroPressable(
            onTap: onCancel,
            label: copy.cancelSelectionTooltip,
            floating: false,
            child: SizedBox.square(
              dimension: ViroSpacing.minTouchTarget,
              child: Center(
                child: ViroIcon(
                  ViroIcons.close,
                  size: 16,
                  color: palette.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
