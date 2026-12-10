import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_colors.dart';
import 'package:viro_team_v2/config/viro_haptics.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_player_chip.dart';
import 'package:viro_team_v2/models/match_lineup.dart';
import 'package:viro_team_v2/models/whiteboard_data.dart';
import 'package:viro_team_v2/services/lineup/lineup_logic.dart';
import 'package:viro_team_v2/widgets/common/whiteboard/volley_court_painter.dart';
import 'package:viro_team_v2/widgets/common/whiteboard/whiteboard_painter.dart';

/// Infos d’affichage d’un membre sur le terrain.
class LineupCourtPlayer {
  const LineupCourtPlayer({
    required this.initials,
    required this.firstName,
    required this.fullName,
    required this.status,
  });

  /// Initiales dans la pastille.
  final String initials;

  /// Prénom affiché sous la pastille.
  final String firstName;

  /// Nom complet pour l’accessibilité des cases.
  final String fullName;

  /// Statut RSVP pour grisage / badge / point.
  final LineupPlayerStatus status;
}

/// Demi-terrain volley avec cases glissables (zones 4-3-2 / 5-6-1 + libéro).
class LineupCourt extends StatelessWidget {
  const LineupCourt({
    super.key,
    required this.slots,
    required this.players,
    required this.selectedId,
    required this.onTapSpot,
    required this.onTapPlayer,
    required this.onDrop,
  });

  final LineupSlots slots;
  final Map<String, LineupCourtPlayer> players;
  final String? selectedId;
  final ValueChanged<LineupSpot> onTapSpot;
  final ValueChanged<String> onTapPlayer;
  final void Function(String memberId, LineupSpot spot) onDrop;

  /// Largeur du rail libéro à droite du terrain.
  static const double _liberoRailWidth = 56;

  /// Ratio largeur/hauteur du demi-terrain (compact pour le banc).
  static const double _courtAspectRatio = 1.7;

  @override
  Widget build(BuildContext context) {
    final colors = WhiteboardColors.of(context.viroPalette);

    // Terrain à gauche, case libéro sur le côté (rail vertical).
    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = ViroSpacing.sm;
        final courtWidth =
            constraints.maxWidth - _liberoRailWidth - gap;
        final courtHeight = courtWidth / _courtAspectRatio;
        final courtSize = Size(courtWidth, courtHeight);
        final courtRect = volleyCourtRect(courtSize, WhiteboardCourt.half);

        return SizedBox(
          height: courtHeight,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: courtWidth,
                height: courtHeight,
                child: Stack(
                  children: [
                    CustomPaint(
                      size: courtSize,
                      painter: _CourtBackdropPainter(colors: colors),
                    ),
                    for (final zone in lineupZoneDisplayOrder)
                      _zoneTarget(
                        context: context,
                        court: courtRect,
                        zone: zone,
                      ),
                  ],
                ),
              ),
              SizedBox(width: gap),
              SizedBox(
                width: _liberoRailWidth,
                child: _LiberoSideSlot(
                  slots: slots,
                  players: players,
                  selectedId: selectedId,
                  awaitingDrop: selectedId != null,
                  onTapSpot: () => onTapSpot(const LiberoSpot()),
                  onTapPlayer: onTapPlayer,
                  onDrop: (memberId) {
                    ViroHaptics.selection();
                    onDrop(memberId, const LiberoSpot());
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Nom affiché pour l’accessibilité d’un occupant.
  String _playerSemanticsName(String memberId) {
    final info = players[memberId];
    if (info == null) return AppCopy.lineup.unknownMemberInitial;
    if (info.fullName.isNotEmpty) return info.fullName;
    if (info.firstName.isNotEmpty) return info.firstName;
    return info.initials;
  }

  Widget _zoneTarget({
    required BuildContext context,
    required Rect court,
    required int zone,
  }) {
    final index = lineupZoneDisplayOrder.indexOf(zone);
    final row = index < 3 ? 0 : 1;
    final col = index % 3;
    final cellW = court.width / 3;
    final cellH = court.height / 2;
    final left = court.left + col * cellW;
    final top = court.top + row * cellH;
    final memberId = slots.zones[zone];
    final spot = ZoneSpot(zone);
    final semanticsLabel = AppCopy.lineup.zoneSpotSemantics(
      zone: zone,
      playerName: memberId == null ? null : _playerSemanticsName(memberId),
    );

    return Positioned(
      left: left,
      top: top,
      width: cellW,
      height: cellH,
      child: DragTarget<String>(
        onWillAcceptWithDetails: (_) => true,
        onAcceptWithDetails: (details) {
          ViroHaptics.selection();
          onDrop(details.data, spot);
        },
        builder: (context, candidate, _) {
          final highlighted =
              candidate.isNotEmpty || (selectedId != null && memberId == null);
          return Semantics(
            button: true,
            selected: memberId != null && selectedId == memberId,
            label: semanticsLabel,
            child: GestureDetector(
              onTap: () {
                // Avec une sélection : placement (échange si la case est prise).
                if (selectedId != null) {
                  onTapSpot(spot);
                } else if (memberId != null) {
                  onTapPlayer(memberId);
                }
              },
              child: ExcludeSemantics(
                child: Center(
                  child: memberId == null
                      ? LineupEmptySpot(
                          label: '$zone',
                          selected: highlighted,
                        )
                      : _draggableOccupant(
                          memberId: memberId,
                          spot: spot,
                        ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _draggableOccupant({
    required String memberId,
    required LineupSpot spot,
  }) {
    final info = players[memberId];
    final chip = LineupPlayerChip(
      initials: info?.initials ?? AppCopy.lineup.unknownMemberInitial,
      firstName: info?.firstName,
      status: info?.status ?? LineupPlayerStatus.notConvoked,
      selected: selectedId == memberId,
      isLibero: spot is LiberoSpot,
    );
    return LongPressDraggable<String>(
      data: memberId,
      feedback: Material(color: Colors.transparent, child: chip),
      childWhenDragging: Opacity(opacity: 0.3, child: chip),
      child: chip,
    );
  }
}

/// Fond du demi-terrain (délègue à [paintVolleyCourt]).
class _CourtBackdropPainter extends CustomPainter {
  _CourtBackdropPainter({required this.colors});

  final WhiteboardColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    paintVolleyCourt(
      canvas,
      size,
      court: WhiteboardCourt.half,
      colors: colors,
    );
  }

  @override
  bool shouldRepaint(covariant _CourtBackdropPainter oldDelegate) =>
      oldDelegate.colors != colors;
}

/// Rail vertical ambre : case libéro à côté du terrain.
class _LiberoSideSlot extends StatelessWidget {
  const _LiberoSideSlot({
    required this.slots,
    required this.players,
    required this.selectedId,
    required this.awaitingDrop,
    required this.onTapSpot,
    required this.onTapPlayer,
    required this.onDrop,
  });

  final LineupSlots slots;
  final Map<String, LineupCourtPlayer> players;
  final String? selectedId;
  final bool awaitingDrop;
  final VoidCallback onTapSpot;
  final ValueChanged<String> onTapPlayer;
  final ValueChanged<String> onDrop;

  String _playerName(String memberId) {
    final info = players[memberId];
    if (info == null) return AppCopy.lineup.unknownMemberInitial;
    if (info.fullName.isNotEmpty) return info.fullName;
    if (info.firstName.isNotEmpty) return info.firstName;
    return info.initials;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final memberId = slots.liberoId;
    final info = memberId == null ? null : players[memberId];
    final semanticsLabel = AppCopy.lineup.liberoSpotSemantics(
      playerName: memberId == null ? null : _playerName(memberId),
    );

    return DragTarget<String>(
      onWillAcceptWithDetails: (_) => true,
      onAcceptWithDetails: (details) => onDrop(details.data),
      builder: (context, candidate, _) {
        final highlighted = candidate.isNotEmpty || awaitingDrop;
        void handleTap() {
          if (selectedId == null && memberId != null) {
            onTapPlayer(memberId);
          } else {
            onTapSpot();
          }
        }

        // L'action est portée par Semantics : le contenu exclu n'est plus
        // activable au lecteur d'écran.
        return Semantics(
          button: true,
          selected: memberId != null && selectedId == memberId,
          label: semanticsLabel,
          onTap: handleTap,
          child: ExcludeSemantics(
            child: Material(
              color: ViroColors.warning.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: handleTap,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: ViroSpacing.xs,
                    vertical: ViroSpacing.sm,
                  ),
                  child: Column(
                    children: [
                      Text(
                        AppCopy.lineup.liberoLabel,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: palette.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const Spacer(),
                      if (memberId == null)
                        LineupEmptySpot(
                          label: 'L',
                          selected: highlighted,
                          amber: true,
                        )
                      else
                        LongPressDraggable<String>(
                          data: memberId,
                          feedback: Material(
                            color: Colors.transparent,
                            child: LineupPlayerChip(
                              initials: info?.initials ??
                                  AppCopy.lineup.unknownMemberInitial,
                              status: info?.status ??
                                  LineupPlayerStatus.notConvoked,
                              selected: selectedId == memberId,
                              isLibero: true,
                              compact: true,
                            ),
                          ),
                          childWhenDragging:
                              const SizedBox(width: 36, height: 36),
                          child: LineupPlayerChip(
                            initials: info?.initials ??
                                AppCopy.lineup.unknownMemberInitial,
                            status: info?.status ??
                                LineupPlayerStatus.notConvoked,
                            selected: selectedId == memberId,
                            isLibero: true,
                            compact: true,
                          ),
                        ),
                      const Spacer(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
