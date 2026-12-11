import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_colors.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/services/lineup/lineup_logic.dart';
import 'package:viro_team_v2/widgets/common/viro_status_badge.dart';

/// Jeton joueur (terrain ou banc) : initiales, prénom optionnel, badge absent.
class LineupPlayerChip extends StatelessWidget {
  const LineupPlayerChip({
    super.key,
    required this.initials,
    required this.status,
    this.firstName,
    this.selected = false,
    this.compact = false,
    this.isLibero = false,
    this.showAbsentBadge = true,
  });

  /// Initiales affichées dans la pastille.
  final String initials;

  /// Statut RSVP / convocation (grisage, badge, point).
  final LineupPlayerStatus status;

  /// Prénom sous la pastille (terrain) ; omis si null.
  final String? firstName;

  /// Surlignage de sélection.
  final bool selected;

  /// Pastille plus petite (banc dense).
  final bool compact;

  /// Teinte ambre (case libéro).
  final bool isLibero;

  /// Badge « Absent » sous la pastille (le banc l’affiche à côté du nom).
  final bool showAbsentBadge;

  /// `true` si le jeton est grisé (absent).
  bool get _dimmed => status == LineupPlayerStatus.absent;

  /// Clé du point RSVP (tests / finders).
  static Key rsvpDotKey(LineupPlayerStatus status) =>
      ValueKey('lineup-rsvp-dot-${status.name}');

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final size = compact ? 36.0 : 44.0;
    // Teinte posée sur la surface de carte : pastille pleine, les lignes du
    // terrain ne transparaissent pas.
    final fill = Color.alphaBlend(
      isLibero
          ? ViroColors.warning.withValues(alpha: 0.22)
          : palette.accent.withValues(alpha: 0.18),
      palette.surfaceCard,
    );
    final border = selected
        ? palette.accent
        : (isLibero ? ViroColors.warning : palette.accent);
    final textColor = _dimmed ? palette.textMuted : palette.textPrimary;

    final token = Opacity(
      opacity: _dimmed ? 0.55 : 1,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: size,
                height: size,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: fill,
                  border: Border.all(
                    color: border,
                    width: selected ? 2.5 : 1.5,
                  ),
                ),
                child: Text(
                  initials,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: textColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (status != LineupPlayerStatus.absent)
                Positioned(
                  right: -2,
                  top: -2,
                  child: _RsvpStatusDot(status: status),
                ),
            ],
          ),
          if (firstName != null && firstName!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              firstName!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: textColor),
            ),
          ],
        ],
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        token,
        if (showAbsentBadge && status == LineupPlayerStatus.absent) ...[
          const SizedBox(height: ViroSpacing.xs),
          ViroStatusBadge(
            label: AppCopy.lineup.absentBadge,
            tone: ViroStatusTone.danger,
            compact: true,
          ),
        ],
      ],
    );
  }
}

/// Point vert (présent), orange (peut-être) ou gris (sans réponse) sur le jeton.
class _RsvpStatusDot extends StatelessWidget {
  const _RsvpStatusDot({required this.status});

  final LineupPlayerStatus status;

  static const double _size = 10;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final color = switch (status) {
      LineupPlayerStatus.present => ViroColors.success,
      LineupPlayerStatus.maybe => ViroColors.warning,
      _ => palette.textMuted,
    };
    return Container(
      key: LineupPlayerChip.rsvpDotKey(status),
      width: _size,
      height: _size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: palette.surfaceCard, width: 1.5),
      ),
    );
  }
}

/// Pastille vide pointillée avec le numéro de zone.
class LineupEmptySpot extends StatelessWidget {
  const LineupEmptySpot({
    super.key,
    required this.label,
    this.selected = false,
    this.amber = false,
  });

  /// Texte au centre (numéro de zone ou « L »).
  final String label;

  /// Mise en avant quand une sélection attend ce spot.
  final bool selected;

  /// Bandeau libéro (ambre).
  final bool amber;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final color = amber ? ViroColors.warning : palette.textMuted;
    return CustomPaint(
      painter: _DashedCirclePainter(
        color: selected ? palette.accent : color,
        strokeWidth: selected ? 2 : 1.5,
      ),
      child: SizedBox(
        width: 44,
        height: 44,
        child: Center(
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: selected ? palette.accent : color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

/// Cercle en pointillés pour une case vide.
class _DashedCirclePainter extends CustomPainter {
  _DashedCirclePainter({required this.color, required this.strokeWidth});

  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final radius = (size.shortestSide - strokeWidth) / 2;
    const dash = 4.0;
    const gap = 3.0;
    final circumference = 2 * 3.141592653589793 * radius;
    final count = (circumference / (dash + gap)).floor();
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: radius,
    );
    for (var i = 0; i < count; i++) {
      final start = (i * (dash + gap)) / radius;
      final sweep = dash / radius;
      canvas.drawArc(rect, start - 1.5708, sweep, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DashedCirclePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}
