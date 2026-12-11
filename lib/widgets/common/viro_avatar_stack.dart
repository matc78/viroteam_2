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

  /// Accent doux + point orange en coin (non confirmé).
  unconfirmed,

  /// Pointillé rouge barré (non dispo / absent).
  unavailable,

  /// Pointillé gris (non convoqué), non barré.
  notConvoked,
}

/// Élément d’une [ViroAvatarStack] : initiale(s) + ton.
class ViroAvatarStackItem {
  const ViroAvatarStackItem({
    required this.label,
    required this.tone,
    this.separated = false,
    this.pending = false,
  });

  /// Texte affiché dans la pastille (ex. initiales ou « ? »).
  final String label;

  /// Style de bordure / fond.
  final ViroAvatarTone tone;

  /// Point orange « non confirmé » en coin, quel que soit le [tone]
  /// (ex. libéro sans réponse) ; implicite pour [ViroAvatarTone.unconfirmed].
  final bool pending;

  /// Décalage horizontal supplémentaire ([gap]) vers la droite (ex. libéro).
  final bool separated;
}

/// Calcule le pas horizontal, le nombre de pastilles visibles et si un
/// dégradé de fin est nécessaire pour tenir dans [width].
///
/// [extraGap] est ajouté à la largeur naturelle et retranché de la largeur
/// utile en mode chevauché / tronqué (ex. écart libéro).
({double step, int shown, bool fade}) avatarStackLayout({
  required int count,
  required double width,
  double size = 26,
  double gap = 4,
  double minStep = 13,
  double extraGap = 0,
}) {
  if (count <= 0) {
    return (step: size + gap, shown: 0, fade: false);
  }
  if (count == 1) {
    return (step: size + gap, shown: 1, fade: false);
  }

  final natural = count * size + (count - 1) * gap + extraGap;
  if (natural <= width) {
    return (step: size + gap, shown: count, fade: false);
  }

  final usefulWidth = width - extraGap;
  var step = (usefulWidth - size) / (count - 1);
  if (step >= minStep) {
    return (step: step, shown: count, fade: false);
  }

  step = minStep;
  final shown = math.max(1, ((usefulWidth - size) / minStep).floor() + 1);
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
/// pastille a un liseré [ViroPalette.surfaceCard]. Un item [separated]
/// est décalé de [gap] vers la droite. Si [semanticLabel] est fourni, la
/// pile est annoncée d’un seul bloc (pastilles exclues).
class ViroAvatarStack extends StatelessWidget {
  const ViroAvatarStack({
    super.key,
    required this.items,
    this.size = 26,
    this.gap = 4,
    this.minStep = 13,
    this.semanticLabel,
  });

  /// Pastilles à afficher (ordre d’affichage déjà résolu par l’appelant).
  final List<ViroAvatarStackItem> items;

  /// Diamètre d’une pastille.
  final double size;

  /// Écart cible quand tout tient sans chevauchement.
  final double gap;

  /// Pas minimal avant de tronquer et activer le fade.
  final double minStep;

  /// Libellé accessible de toute la pile ; `null` = pas de [Semantics] ajouté.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final separatedCount =
            items.where((item) => item.separated).length;
        final extraGap = separatedCount * gap;
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : items.length * size + (items.length - 1) * gap + extraGap;
        final layout = avatarStackLayout(
          count: items.length,
          width: width,
          size: size,
          gap: gap,
          minStep: minStep,
          extraGap: extraGap,
        );
        final shown = math.min(layout.shown, items.length);
        final shownExtra = items
            .take(shown)
            .where((item) => item.separated)
            .length *
            gap;
        final stackWidth = shown <= 1
            ? size
            : size + layout.step * (shown - 1) + shownExtra;

        var cumulativeExtra = 0.0;
        final lefts = <double>[];
        for (var i = 0; i < shown; i++) {
          if (items[i].separated) {
            cumulativeExtra += gap;
          }
          lefts.add(i * layout.step + cumulativeExtra);
        }

        Widget stack = SizedBox(
          width: stackWidth.clamp(0, width),
          height: size,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              for (var i = shown - 1; i >= 0; i--)
                Positioned(
                  left: lefts[i],
                  child: Opacity(
                    opacity: avatarStackFadeOpacity(
                      index: i,
                      shown: shown,
                      fade: layout.fade,
                    ),
                    child: ViroAvatarDot(item: items[i], size: size),
                  ),
                ),
            ],
          ),
        );

        final label = semanticLabel;
        if (label != null) {
          stack = Semantics(
            container: true,
            label: label,
            child: ExcludeSemantics(child: stack),
          );
        }

        return stack;
      },
    );
  }
}

/// Pastille circulaire d’initiale selon le [ViroAvatarTone] (pile ou
/// mini-terrain). Un non-confirmé garde le style normal avec un point
/// orange en coin, comme les jetons de l’écran de compo.
class ViroAvatarDot extends StatelessWidget {
  const ViroAvatarDot({super.key, required this.item, this.size = 26});

  /// Initiale(s) et ton.
  final ViroAvatarStackItem item;

  /// Diamètre de la pastille.
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final style = _toneStyle(item.tone, palette);
    final statusDotSize = math.max(7.0, size * 0.3);

    final dot = CustomPaint(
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
          maxLines: 1,
          style: TextStyle(
            fontSize: size * 0.4,
            fontWeight: FontWeight.w700,
            color: style.foreground,
            height: 1,
          ),
        ),
      ),
    );

    if (item.tone != ViroAvatarTone.unconfirmed && !item.pending) {
      return SizedBox.square(dimension: size, child: dot);
    }

    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          dot,
          Positioned(
            right: -1,
            top: -1,
            child: Container(
              width: statusDotSize,
              height: statusDotSize,
              decoration: BoxDecoration(
                color: ViroColors.warning,
                shape: BoxShape.circle,
                border: Border.all(color: palette.surfaceCard, width: 1.5),
              ),
            ),
          ),
        ],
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
        fill: palette.accent.withValues(alpha: 0.14),
        border: palette.accent.withValues(alpha: 0.55),
        foreground: palette.brandText,
        dashed: false,
        strike: false,
      ),
    ViroAvatarTone.unavailable => (
        fill: ViroColors.error.withValues(alpha: 0.08),
        border: ViroColors.error,
        foreground: palette.errorText,
        dashed: true,
        strike: true,
      ),
    ViroAvatarTone.notConvoked => (
        fill: palette.textMuted.withValues(alpha: 0.08),
        border: palette.textMuted,
        foreground: palette.textMuted,
        dashed: true,
        strike: false,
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
