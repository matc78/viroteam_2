import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_haptics.dart';
import 'package:viro_team_v2/config/viro_motion.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_player_chip.dart';
import 'package:viro_team_v2/services/lineup/lineup_logic.dart';
import 'package:viro_team_v2/widgets/common/viro_status_badge.dart';

/// Échelle du fantôme avatar au démarrage du drag.
const double _dragFeedbackScale = 1.12;

/// Tuile banc : tap pour sélectionner ; drag avatar immédiat ; long-press
/// sur le nom pour drag (le swipe vertical sur le nom scroll la liste).
class LineupBenchPlayerTile extends StatelessWidget {
  const LineupBenchPlayerTile({
    super.key,
    required this.memberId,
    required this.initials,
    required this.firstName,
    required this.lastName,
    required this.fullName,
    required this.status,
    required this.selected,
    required this.onTap,
    this.onDragStarted,
    this.highlighted = false,
  });

  /// Début du glisser (ex. refermer le tiroir du banc).
  final VoidCallback? onDragStarted;

  /// Un titulaire glissé survole la tuile (échange au dépôt).
  final bool highlighted;

  /// Id membre (payload du drag).
  final String memberId;

  /// Initiales du jeton.
  final String initials;

  /// Prénom pour le libellé dense.
  final String firstName;

  /// Nom de famille pour le libellé dense (tronqué si besoin).
  final String lastName;

  /// Nom complet pour l’accessibilité.
  final String fullName;

  /// Statut RSVP (absent = grisé, non draggable).
  final LineupPlayerStatus status;

  /// Joueur actuellement sélectionné.
  final bool selected;

  /// Tap pour sélectionner / désélectionner.
  final VoidCallback onTap;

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

  void _handleDragStarted() {
    ViroHaptics.selection();
    onDragStarted?.call();
  }

  /// Avatar compact (liste et fantôme de drag).
  Widget _avatarChip({bool dimmed = false}) {
    final chip = LineupPlayerChip(
      initials: initials,
      status: status,
      selected: selected,
      compact: true,
      showAbsentBadge: false,
    );
    if (!dimmed) return chip;
    return Opacity(opacity: 0.35, child: chip);
  }

  /// Fantôme : avatar seul, scale d’entrée.
  Widget _feedback() => Material(
    color: Colors.transparent,
    child: _DragAvatarFeedback(child: _avatarChip()),
  );

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final textStyle = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: status == LineupPlayerStatus.absent
          ? palette.textMuted
          : palette.textPrimary,
    );

    final nameLabel = LayoutBuilder(
      builder: (context, constraints) {
        final style = textStyle ?? const TextStyle();
        final label = formatBenchDisplayName(
          firstName: firstName,
          lastName: lastName,
          maxWidth: constraints.maxWidth,
          measureWidth: (text) => _measureTextWidth(
            text,
            style,
            Directionality.of(context),
            MediaQuery.textScalerOf(context),
          ),
        );
        return Text(
          label,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.clip,
          style: style,
        );
      },
    );

    final nameTap = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: nameLabel,
    );

    // Avatar : drag immédiat (poignée). Nom : tap + scroll ; long-press → drag.
    final Widget avatar;
    final Widget name;
    if (_draggable) {
      avatar = Draggable<String>(
        data: memberId,
        onDragStarted: _handleDragStarted,
        feedback: _feedback(),
        childWhenDragging: _avatarChip(dimmed: true),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: _avatarChip(),
        ),
      );
      name = LongPressDraggable<String>(
        data: memberId,
        delay: const Duration(milliseconds: 200),
        onDragStarted: _handleDragStarted,
        feedback: _feedback(),
        childWhenDragging: Opacity(opacity: 0.35, child: nameTap),
        child: nameTap,
      );
    } else {
      avatar = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: _avatarChip(),
      );
      name = nameTap;
    }

    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected,
        label: AppCopy.lineup.benchPlayerSemantics(
          fullName: fullName,
          statusLabel: _statusLabel,
        ),
        onTap: onTap,
        child: ExcludeSemantics(
          // Case pilule : fond doux, liseré accent quand sélectionnée.
          child: AnimatedContainer(
            duration: ViroMotion.fast,
            curve: ViroMotion.emphasis,
            decoration: BoxDecoration(
              color: selected || highlighted
                  ? palette.accent.withValues(alpha: 0.12)
                  : palette.surfaceSubtle,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: selected || highlighted
                    ? palette.accent
                    : palette.border,
                width: selected || highlighted ? 1.5 : 1,
              ),
            ),
            padding: const EdgeInsets.fromLTRB(
              ViroSpacing.xs,
              ViroSpacing.xs,
              ViroSpacing.sm,
              ViroSpacing.xs,
            ),
            child: Row(
              children: [
                avatar,
                const SizedBox(width: ViroSpacing.sm),
                Expanded(child: name),
                if (status == LineupPlayerStatus.absent) ...[
                  const SizedBox(width: ViroSpacing.xs),
                  ViroStatusBadge(
                    label: AppCopy.lineup.absentBadge,
                    tone: ViroStatusTone.danger,
                    compact: true,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Mesure la largeur d’une chaîne avec [style] et le [textScaler] système.
double _measureTextWidth(
  String text,
  TextStyle style,
  TextDirection direction,
  TextScaler textScaler,
) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    maxLines: 1,
    textDirection: direction,
    textScaler: textScaler,
  )..layout();
  return painter.width;
}

/// Fantôme de drag : avatar seul avec scale d’entrée.
class _DragAvatarFeedback extends StatelessWidget {
  const _DragAvatarFeedback({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1, end: _dragFeedbackScale),
      duration: ViroMotion.fast,
      curve: ViroMotion.emphasis,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: child,
    );
  }
}
