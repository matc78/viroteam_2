import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_player_chip.dart';
import 'package:viro_team_v2/services/lineup/lineup_logic.dart';
import 'package:viro_team_v2/widgets/common/viro_pressable.dart';

/// Tuile d’un convoqué sur le banc (tap + éventuellement glisser).
class LineupBenchPlayerTile extends StatelessWidget {
  const LineupBenchPlayerTile({
    super.key,
    required this.memberId,
    required this.initials,
    required this.fullName,
    required this.status,
    required this.selected,
    required this.onTap,
    this.feedback,
  });

  /// Id membre (payload du drag).
  final String memberId;

  /// Initiales du jeton.
  final String initials;

  /// Nom affiché à côté du jeton.
  final String fullName;

  /// Statut RSVP (absent = grisé, non draggable).
  final LineupPlayerStatus status;

  /// Joueur actuellement sélectionné.
  final bool selected;

  /// Tap pour sélectionner / désélectionner.
  final VoidCallback onTap;

  /// Widget fantôme pendant le drag (null = pas de drag).
  final Widget? feedback;

  /// `true` si l’absent ne peut pas être glissé depuis le banc.
  bool get _draggable => status != LineupPlayerStatus.absent;

  /// Libellé de statut pour l’accessibilité.
  String get _statusLabel {
    final copy = AppCopy.lineup;
    return switch (status) {
      LineupPlayerStatus.present => copy.statusPresent,
      LineupPlayerStatus.maybe => copy.statusMaybe,
      LineupPlayerStatus.unanswered => copy.statusUnanswered,
      LineupPlayerStatus.absent => copy.absentBadge,
      LineupPlayerStatus.notConvoked => copy.statusNotConvoked,
    };
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final child = MergeSemantics(
      child: Semantics(
        selected: selected,
        child: ViroPressable(
          onTap: onTap,
          label: AppCopy.lineup.benchPlayerSemantics(
            fullName: fullName,
            statusLabel: _statusLabel,
          ),
          floating: false,
          child: ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: ViroSpacing.sm,
                vertical: ViroSpacing.xs,
              ),
              child: Row(
                children: [
                  LineupPlayerChip(
                    initials: initials,
                    status: status,
                    selected: selected,
                    compact: true,
                  ),
                  const SizedBox(width: ViroSpacing.sm),
                  Expanded(
                    child: Text(
                      fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: status == LineupPlayerStatus.absent
                                ? palette.textMuted
                                : palette.textPrimary,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (!_draggable || feedback == null) return child;

    return LongPressDraggable<String>(
      data: memberId,
      feedback: Material(
        color: Colors.transparent,
        child: feedback,
      ),
      childWhenDragging: Opacity(opacity: 0.35, child: child),
      child: child,
    );
  }
}
