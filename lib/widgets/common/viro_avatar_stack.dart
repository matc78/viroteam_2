import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_colors.dart';
import 'package:viro_team_v2/config/viro_palette.dart';

/// Tonalité visuelle d’une pastille d’initiale dans [ViroAvatarStack].
enum ViroAvatarTone {
  /// Accent doux (titulaire OK).
  normal,

  /// Ambre (libéro).
  libero,

  /// Pointillé orange (non confirmé).
  unconfirmed,

  /// Pointillé rouge barré (non dispo / absent).
  unavailable,
}

/// Élément d’une [ViroAvatarStack] : initiale(s) + ton.
class ViroAvatarStackItem {
  const ViroAvatarStackItem({required this.label, required this.tone});

  /// Texte affiché dans la pastille (ex. initiales ou « ? »).
  final String label;

  /// Style de bordure / fond.
  final ViroAvatarTone tone;
}

/// Calcule le pas horizontal, le nombre de pastilles visibles et si un
/// dégradé de fin est nécessaire pour tenir dans [width].
({double step, int shown, bool fade}) avatarStackLayout({
  required int count,
  required double width,
  double size = 26,
  double gap = 4,
  double minStep = 13,
}) {
  if (count <= 0) {
    return (step: size + gap, shown: 0, fade: false);
  }
  if (count == 1) {
    return (step: size + gap, shown: 1, fade: false);
  }

  final natural = count * size + (count - 1) * gap;
  if (natural <= width) {
    return (step: size + gap, shown: count, fade: false);
  }

  var step = (width - size) / (count - 1);
  if (step >= minStep) {
    return (step: step, shown: count, fade: false);
  }

  step = minStep;
  final shown = math.max(1, ((width - size) / minStep).floor() + 1);
  return (step: step, shown: shown, fade: true);
}

/// Opacité d’une pastille quand [fade] est actif (les 4 dernières baissent
/// jusqu’au plancher 0.12).
double avatarStackFadeOpacity({
  required int index,
  required int shown,
  required bool fade,
}) {
  if (!fade || shown <= 0) return 1;
  final fadeCount = math.min(4, shown);
  final fadeStart = shown - fadeCount;
  if (index < fadeStart) return 1;
  final rank = index - fadeStart;
  if (fadeCount == 1) return 0.12;
  final t = rank / (fadeCount - 1);
  return 1.0 - t * (1.0 - 0.12);
}

/// Pile horizontale d’initiales responsive (chevauchement puis dégradé).
///
/// La première pastille est dessinée au-dessus des suivantes ; chaque
/// pastille a un liseré [ViroPalette.surfaceCard].
class ViroAvatarStack extends StatelessWidget {
  const ViroAvatarStack({
    super.key,
    required this.items,
    this.size = 26,
    this.gap = 4,
    this.minStep = 13,
  });

  /// Pastilles à afficher (ordre d’affichage déjà résolu par l’appelant).
  final List<ViroAvatarStackItem> items;

  /// Diamètre d’une pastille.
  final double size;

  /// Écart cible quand tout tient sans chevauchement.
  final double gap;

  /// Pas minimal avant de tronquer et activer le fade.
  final double minStep;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : items.length * size + (items.length - 1) * gap;
        final layout = avatarStackLayout(
          count: items.length,
          width: width,
          size: size,
          gap: gap,
          minStep: minStep,
        );
        final shown = math.min(layout.shown, items.length);
        final stackWidth =
            shown <= 1 ? size : size + layout.step * (shown - 1);

        return SizedBox(
          width: stackWidth.clamp(0, width),
          height: size,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              for (var i = shown - 1; i >= 0; i--)
                Positioned(
                  left: i * layout.step,
                  child: Opacity(
                    opacity: avatarStackFadeOpacity(
                      index: i,
                      shown: shown,
                      fade: layout.fade,
                    ),
                    child: _AvatarDot(item: items[i], size: size),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Pastille circulaire d’initiale selon le [ViroAvatarTone].
class _AvatarDot extends StatelessWidget {
  const _AvatarDot({required this.item, required this.size});

  final ViroAvatarStackItem item;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final style = _toneStyle(item.tone, palette);

    return CustomPaint(
      size: Size.square(size),
      painter: _AvatarDotPainter(
        fill: style.fill,
        border: style.border,
        rim: palette.surfaceCard,
        dashed: style.dashed,
        strike: style.strike,
      ),
      child: Center(
        child: Text(
          item.label,
          style: TextStyle(
            fontSize: size * 0.38,
            fontWeight: FontWeight.w700,
            color: style.foreground,
            height: 1,
          ),
        ),
      ),
    );
  }
}

({Color fill, Color border, Color foreground, bool dashed, bool strike})
_toneStyle(ViroAvatarTone tone, ViroPalette palette) {
  return switch (tone) {
    ViroAvatarTone.normal => (
        fill: palette.accent.withValues(alpha: 0.14),
        border: palette.accent.withValues(alpha: 0.55),
        foreground: palette.brandText,
        dashed: false,
        strike: false,
      ),
    ViroAvatarTone.libero => (
        fill: ViroColors.warning.withValues(alpha: 0.16),
        border: ViroColors.warning,
        foreground: palette.warningText,
        dashed: false,
        strike: false,
      ),
    ViroAvatarTone.unconfirmed => (
        fill: ViroColors.warning.withValues(alpha: 0.08),
        border: ViroColors.warning,
        foreground: palette.warningText,
        dashed: true,
        strike: false,
      ),
    ViroAvatarTone.unavailable => (
        fill: ViroColors.error.withValues(alpha: 0.08),
        border: ViroColors.error,
        foreground: palette.errorText,
        dashed: true,
        strike: true,
      ),
  };
}

/// Dessine fond, liseré, bordure (pleine ou pointillée) et barre.
class _AvatarDotPainter extends CustomPainter {
  _AvatarDotPainter({
    required this.fill,
    required this.border,
    required this.rim,
    required this.dashed,
    required this.strike,
  });

  final Color fill;
  final Color border;
  final Color rim;
  final bool dashed;
  final bool strike;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    canvas.drawCircle(center, radius + 1.5, Paint()..color = rim);
    canvas.drawCircle(center, radius, Paint()..color = fill);

    final stroke = Paint()
      ..color = border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    if (dashed) {
      _drawDashedCircle(canvas, center, radius - 0.75, stroke);
    } else {
      canvas.drawCircle(center, radius - 0.75, stroke);
    }

    if (strike) {
      final inset = size.width * 0.22;
      canvas.drawLine(
        Offset(inset, size.height - inset),
        Offset(size.width - inset, inset),
        stroke,
      );
    }
  }

  void _drawDashedCircle(
    Canvas canvas,
    Offset center,
    double radius,
    Paint paint,
  ) {
    const dashCount = 18;
    const dashSweep = (2 * math.pi) / dashCount * 0.55;
    const gapSweep = (2 * math.pi) / dashCount * 0.45;
    var start = -math.pi / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    for (var i = 0; i < dashCount; i++) {
      canvas.drawArc(rect, start, dashSweep, false, paint);
      start += dashSweep + gapSweep;
    }
  }

  @override
  bool shouldRepaint(covariant _AvatarDotPainter oldDelegate) =>
      oldDelegate.fill != fill ||
      oldDelegate.border != border ||
      oldDelegate.rim != rim ||
      oldDelegate.dashed != dashed ||
      oldDelegate.strike != strike;
}
