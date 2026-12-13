import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/home/widgets/club_selector_bar.dart';
import 'package:viro_team_v2/widgets/common/viro_count_badge.dart';
import 'package:viro_team_v2/widgets/common/viro_pressable.dart';

/// Bouton chat flottant à droite de la barre : pastille peinte, badge de
/// messages non lus, et remontée du centre global de la bulle.
class ClubSelectorBarChatButton extends StatelessWidget {
  const ClubSelectorBarChatButton({
    super.key,
    required this.onTap,
    this.badgeCount,
  });

  final void Function(Offset bubbleOrigin) onTap;
  final int? badgeCount;

  static const double _size = ClubSelectorBar.chatButtonSize;

  /// Relève le centre global de la bulle puis notifie [onTap].
  void _handleTap(BuildContext context) {
    final box = context.findRenderObject() as RenderBox?;
    final origin = box != null && box.hasSize
        ? box.localToGlobal(box.size.center(Offset.zero))
        : Offset.zero;
    onTap(origin);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final hasBadge = badgeCount != null;

    return ViroPressable(
      onTap: () => _handleTap(context),
      borderRadius: BorderRadius.circular(_size / 2),
      floating: false,
      minSize: _size,
      label: AppCopy.chat.chatEntryWithUnread(badgeCount ?? 0),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: _size,
            height: _size,
            child: CustomPaint(
              painter: ClubSelectorBarCirclePainter(palette),
              child: Center(
                child: ViroIcon(
                  ViroIcons.chatFill,
                  size: 22,
                  color: palette.accent,
                ),
              ),
            ),
          ),
          if (hasBadge)
            Positioned(
              top: -2,
              right: -2,
              child: ExcludeSemantics(
                child: ViroCountBadge(
                  count: badgeCount!,
                  outlineColor: context.viroPalette.surfaceCard,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Peint le pastille ronde du bouton chat (ombre + dégradé + contour).
class ClubSelectorBarCirclePainter extends CustomPainter {
  const ClubSelectorBarCirclePainter(this.palette);

  final ViroPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2 - 1;

    canvas.drawCircle(
      center.translate(0, 3),
      radius,
      Paint()
        ..color = palette.shadowTint.withValues(
          alpha: 0.12 * palette.shadowStrength,
        )
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawCircle(
      center.translate(0, 1),
      radius,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.04)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );

    final bounds = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.surfaceCard, palette.accentSofter],
        ).createShader(bounds),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25
        ..color = palette.accentSoft,
    );
  }

  @override
  bool shouldRepaint(covariant ClubSelectorBarCirclePainter oldDelegate) =>
      oldDelegate.palette != palette;
}
