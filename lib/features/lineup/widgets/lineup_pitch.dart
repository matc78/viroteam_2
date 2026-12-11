import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_haptics.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_motion.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_court.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_pitch_painter.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_player_chip.dart';
import 'package:viro_team_v2/models/match_lineup.dart';
import 'package:viro_team_v2/services/lineup/lineup_formations.dart';
import 'package:viro_team_v2/services/lineup/lineup_logic.dart';
import 'package:viro_team_v2/widgets/common/viro_pressable.dart';
import 'package:viro_team_v2/widgets/common/viro_status_badge.dart';

/// Terrain entier d'un sport à formation (foot, rugby, hand, basket) : une
/// case par poste, placement au tap ou au glisser-déposer.
///
/// Remplit la place donnée ; [aspectRatio] la fixe quand le banc est affiché
/// dessous.
class LineupPitch extends StatelessWidget {
  const LineupPitch({
    super.key,
    required this.formation,
    required this.slots,
    required this.players,
    required this.selectedId,
    required this.onTapSpot,
    required this.onTapPlayer,
    required this.onDrop,
    this.readOnly = false,
    this.aspectRatio,
    this.onFormationTap,
  });

  final LineupFormation formation;
  final LineupSlots slots;
  final Map<String, LineupCourtPlayer> players;
  final String? selectedId;
  final ValueChanged<LineupSpot> onTapSpot;
  final ValueChanged<String> onTapPlayer;
  final void Function(String memberId, LineupSpot spot) onDrop;

  /// Compo d'un collègue : ni tap ni glisser-déposer.
  final bool readOnly;

  /// Ratio largeur/hauteur imposé, `null` pour remplir la place.
  final double? aspectRatio;

  /// Ouvre le choix de formation ; pastille affichée seulement si le sport
  /// en propose plusieurs (lecture seule : pastille inerte).
  final VoidCallback? onFormationTap;

  /// Au-delà de 11 titulaires, jetons compacts pour que les lignes tiennent.
  bool get _compact => formation.slotCount > 11;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final colors = LineupPitchColors.of(palette, formation.sport);
    final multipleFormations = lineupFormationsFor(formation.sport).length > 1;

    final pitch = ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          return Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: LineupPitchPainter(
                    sport: formation.sport,
                    colors: colors,
                  ),
                ),
              ),
              IgnorePointer(
                ignoring: readOnly,
                child: Stack(
                  children: [
                    for (final position in formation.positions)
                      _positioned(size, position),
                  ],
                ),
              ),
              if (multipleFormations)
                Positioned(
                  top: ViroSpacing.sm,
                  left: ViroSpacing.sm,
                  child: _FormationPill(
                    label: AppCopy.lineup.formationLabel(formation.id),
                    onTap: readOnly ? null : onFormationTap,
                  ),
                ),
            ],
          );
        },
      ),
    );

    final ratio = aspectRatio;
    return ratio == null
        ? pitch
        : AspectRatio(aspectRatio: ratio, child: pitch);
  }

  Widget _positioned(Size size, LineupPosition position) {
    // Une case par cinquième de largeur : deux postes voisins (écart 0,2)
    // ne se chevauchent pas.
    final cellWidth = (size.width / 5).clamp(56.0, 96.0);
    final cellHeight = _compact ? 76.0 : 88.0;
    final left = (position.x * size.width - cellWidth / 2).clamp(
      0.0,
      (size.width - cellWidth).clamp(0.0, double.infinity),
    );
    final top = (position.y * size.height - cellHeight / 2).clamp(
      0.0,
      (size.height - cellHeight).clamp(0.0, double.infinity),
    );
    return Positioned(
      key: ValueKey('lineup-pitch-slot-${position.slot}'),
      left: left,
      top: top,
      width: cellWidth,
      height: cellHeight,
      child: _slotTarget(position),
    );
  }

  String _playerSemanticsName(String memberId) {
    final info = players[memberId];
    if (info == null) return AppCopy.lineup.unknownMemberInitial;
    if (info.fullName.isNotEmpty) return info.fullName;
    if (info.firstName.isNotEmpty) return info.firstName;
    return info.initials;
  }

  Widget _slotTarget(LineupPosition position) {
    final copy = AppCopy.lineup;
    final memberId = slots.zones[position.slot];
    final spot = ZoneSpot(position.slot);
    final shortLabel = copy.positionShortLabel(position);

    return DragTarget<String>(
      onWillAcceptWithDetails: (details) => details.data != memberId,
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
          label: copy.positionSpotSemantics(
            position: position,
            playerName: memberId == null
                ? null
                : _playerSemanticsName(memberId),
          ),
          onTap: readOnly ? null : () => _handleTap(memberId, spot),
          child: ExcludeSemantics(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _handleTap(memberId, spot),
              child: Align(
                alignment: Alignment.topCenter,
                child: memberId == null
                    ? _emptySpot(shortLabel, highlighted)
                    : _occupant(memberId, shortLabel, highlighted),
              ),
            ),
          ),
        );
      },
    );
  }

  void _handleTap(String? memberId, LineupSpot spot) {
    // Avec une sélection : placement (échange si la case est prise).
    if (selectedId != null) {
      onTapSpot(spot);
    } else if (memberId != null) {
      onTapPlayer(memberId);
    }
  }

  Widget _emptySpot(String label, bool highlighted) {
    final spot = LineupEmptySpot(label: label, selected: highlighted);
    if (!_compact) return spot;
    return SizedBox.square(dimension: 38, child: FittedBox(child: spot));
  }

  Widget _occupant(String memberId, String shortLabel, bool highlighted) {
    final info = players[memberId];
    final chip = LineupPlayerChip(
      initials: info?.initials ?? AppCopy.lineup.unknownMemberInitial,
      firstName: info?.firstName,
      status: info?.status ?? LineupPlayerStatus.notConvoked,
      selected: selectedId == memberId || highlighted,
      compact: _compact,
      showAbsentBadge: false,
    );
    final token = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        chip,
        const SizedBox(height: 2),
        ViroStatusBadge(
          label: shortLabel,
          tone: ViroStatusTone.neutral,
          compact: true,
        ),
      ],
    );
    // Glisser direct (sans appui long) : le terrain ne défile pas. Survolée
    // pendant un glisser, la case grossit (comme au volley).
    return Draggable<String>(
      data: memberId,
      onDragStarted: ViroHaptics.selection,
      feedback: Material(color: Colors.transparent, child: chip),
      childWhenDragging: Opacity(opacity: 0.3, child: token),
      child: AnimatedScale(
        scale: highlighted ? 1.15 : 1,
        duration: ViroMotion.fast,
        child: token,
      ),
    );
  }
}

/// Pastille de formation en haut à gauche du terrain (`4-3-3 ▾`).
class _FormationPill extends StatelessWidget {
  const _FormationPill({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final textTheme = Theme.of(context).textTheme;
    final pill = Container(
      constraints: const BoxConstraints(minHeight: 32),
      padding: const EdgeInsets.symmetric(
        horizontal: ViroSpacing.sm + 2,
        vertical: ViroSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: palette.surfaceCard.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: textTheme.labelLarge?.copyWith(
              color: palette.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: ViroSpacing.xs),
            ViroIcon(ViroIcons.chevronDown, size: 14, color: palette.accent),
          ],
        ],
      ),
    );
    if (onTap == null) {
      return Semantics(
        label: AppCopy.lineup.formationSemantics(label),
        child: ExcludeSemantics(child: pill),
      );
    }
    return ViroPressable(
      onTap: onTap,
      label: AppCopy.lineup.formationSemantics(label),
      floating: false,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: ViroSpacing.minTouchTarget,
        ),
        child: Center(widthFactor: 1, child: pill),
      ),
    );
  }
}
