import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_colors.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/services/lineup/lineup_formations.dart';

/// Couleurs du terrain de compo, dérivées de la palette.
@immutable
class LineupPitchColors {
  const LineupPitchColors({
    required this.surface,
    required this.stripe,
    required this.lines,
  });

  /// Pelouse (foot, rugby) ou parquet (hand, basket), teinte douce comme le
  /// tableau blanc.
  factory LineupPitchColors.of(ViroPalette palette, LineupSport sport) {
    final grass = sport == LineupSport.football || sport == LineupSport.rugby;
    final base = grass ? ViroColors.sportGreen : ViroColors.sportOrange;
    return LineupPitchColors(
      surface: base.withValues(alpha: 0.16),
      stripe: grass ? base.withValues(alpha: 0.07) : Colors.transparent,
      lines: palette.textSecondary.withValues(alpha: 0.45),
    );
  }

  final Color surface;

  /// Bandes de tonte (transparent sur un parquet).
  final Color stripe;
  final Color lines;

  @override
  bool operator ==(Object other) =>
      other is LineupPitchColors &&
      other.surface == surface &&
      other.stripe == stripe &&
      other.lines == lines;

  @override
  int get hashCode => Object.hash(surface, stripe, lines);
}

/// Dessine un terrain entier vu de dessus, but adverse en haut, selon le
/// sport (lignes simplifiées, sans cotes réglementaires).
class LineupPitchPainter extends CustomPainter {
  LineupPitchPainter({required this.sport, required this.colors});

  final LineupSport sport;
  final LineupPitchColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = colors.surface);
    if (colors.stripe.a > 0) {
      const bands = 10;
      final bandHeight = size.height / bands;
      final stripe = Paint()..color = colors.stripe;
      for (var i = 0; i < bands; i += 2) {
        canvas.drawRect(
          Rect.fromLTWH(0, i * bandHeight, size.width, bandHeight),
          stripe,
        );
      }
    }

    final line = Paint()
      ..color = colors.lines
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final inset = math.min(size.width, size.height) * 0.04;
    final field = rect.deflate(inset);
    canvas.drawRect(field, line);

    switch (sport) {
      case LineupSport.football:
        _paintFootball(canvas, field, line);
      case LineupSport.rugby:
        _paintRugby(canvas, field, line);
      case LineupSport.handball:
        _paintHandball(canvas, field, line);
      case LineupSport.basketball:
        _paintBasketball(canvas, field, line);
      case LineupSport.volleyball:
        canvas.drawLine(field.centerLeft, field.centerRight, line);
    }
  }

  void _paintFootball(Canvas canvas, Rect field, Paint line) {
    canvas.drawLine(field.centerLeft, field.centerRight, line);
    canvas.drawCircle(field.center, field.width * 0.14, line);
    canvas.drawCircle(field.center, 2, line..style = PaintingStyle.fill);
    line.style = PaintingStyle.stroke;
    for (final top in [true, false]) {
      final boxWidth = field.width * 0.56;
      final boxDepth = field.height * 0.15;
      final goalWidth = field.width * 0.26;
      final goalDepth = field.height * 0.055;
      final y = top ? field.top : field.bottom;
      final sign = top ? 1.0 : -1.0;
      canvas.drawRect(
        Rect.fromPoints(
          Offset(field.center.dx - boxWidth / 2, y),
          Offset(field.center.dx + boxWidth / 2, y + sign * boxDepth),
        ),
        line,
      );
      canvas.drawRect(
        Rect.fromPoints(
          Offset(field.center.dx - goalWidth / 2, y),
          Offset(field.center.dx + goalWidth / 2, y + sign * goalDepth),
        ),
        line,
      );
      // Arc de la surface.
      final arcRadius = field.width * 0.12;
      final arcCenter = Offset(
        field.center.dx,
        y + sign * (boxDepth - arcRadius * 0.55),
      );
      canvas.drawArc(
        Rect.fromCircle(center: arcCenter, radius: arcRadius),
        top ? 0.55 : math.pi + 0.55,
        math.pi - 1.1,
        false,
        line,
      );
    }
  }

  void _paintRugby(Canvas canvas, Rect field, Paint line) {
    final inGoal = field.height * 0.06;
    final playing = Rect.fromLTRB(
      field.left,
      field.top + inGoal,
      field.right,
      field.bottom - inGoal,
    );
    // Lignes d'essai, 22 m, médiane ; 10 m en pointillés.
    canvas.drawLine(playing.topLeft, playing.topRight, line);
    canvas.drawLine(playing.bottomLeft, playing.bottomRight, line);
    canvas.drawLine(playing.centerLeft, playing.centerRight, line);
    for (final ratio in [0.22, 0.78]) {
      final y = playing.top + playing.height * ratio;
      canvas.drawLine(Offset(playing.left, y), Offset(playing.right, y), line);
    }
    for (final ratio in [0.4, 0.6]) {
      _dashedLine(
        canvas,
        Offset(playing.left, playing.top + playing.height * ratio),
        Offset(playing.right, playing.top + playing.height * ratio),
        line,
      );
    }
    // Poteaux.
    for (final y in [playing.top, playing.bottom]) {
      final half = field.width * 0.06;
      canvas.drawLine(
        Offset(field.center.dx - half, y),
        Offset(field.center.dx + half, y),
        line..strokeWidth = 3,
      );
      line.strokeWidth = 1.5;
    }
  }

  void _paintHandball(Canvas canvas, Rect field, Paint line) {
    canvas.drawLine(field.centerLeft, field.centerRight, line);
    for (final top in [true, false]) {
      final y = top ? field.top : field.bottom;
      final center = Offset(field.center.dx, y);
      // Zone des 6 m (pleine) et des 9 m (pointillés), en demi-ellipses.
      final six = Rect.fromCenter(
        center: center,
        width: field.width * 0.72,
        height: field.height * 0.3,
      );
      canvas.drawArc(six, top ? 0 : math.pi, math.pi, false, line);
      final nine = Rect.fromCenter(
        center: center,
        width: field.width * 0.98,
        height: field.height * 0.46,
      );
      _dashedArc(canvas, nine, top ? 0 : math.pi, math.pi, line);
    }
  }

  void _paintBasketball(Canvas canvas, Rect field, Paint line) {
    canvas.drawLine(field.centerLeft, field.centerRight, line);
    canvas.drawCircle(field.center, field.width * 0.13, line);
    for (final top in [true, false]) {
      final y = top ? field.top : field.bottom;
      final sign = top ? 1.0 : -1.0;
      final keyWidth = field.width * 0.32;
      final keyDepth = field.height * 0.2;
      canvas.drawRect(
        Rect.fromPoints(
          Offset(field.center.dx - keyWidth / 2, y),
          Offset(field.center.dx + keyWidth / 2, y + sign * keyDepth),
        ),
        line,
      );
      // Ligne à 3 points.
      final three = Rect.fromCenter(
        center: Offset(field.center.dx, y),
        width: field.width * 0.88,
        height: field.height * 0.5,
      );
      canvas.drawArc(three, top ? 0 : math.pi, math.pi, false, line);
      // Panier.
      canvas.drawCircle(
        Offset(field.center.dx, y + sign * field.height * 0.035),
        field.width * 0.025,
        line,
      );
    }
  }

  void _dashedLine(Canvas canvas, Offset from, Offset to, Paint paint) {
    const dash = 6.0;
    const gap = 5.0;
    final total = (to - from).distance;
    final direction = (to - from) / total;
    for (var start = 0.0; start < total; start += dash + gap) {
      final end = math.min(start + dash, total);
      canvas.drawLine(from + direction * start, from + direction * end, paint);
    }
  }

  void _dashedArc(
    Canvas canvas,
    Rect oval,
    double startAngle,
    double sweep,
    Paint paint,
  ) {
    const segments = 28;
    final step = sweep / segments;
    for (var i = 0; i < segments; i += 2) {
      canvas.drawArc(oval, startAngle + i * step, step, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant LineupPitchPainter oldDelegate) =>
      oldDelegate.sport != sport || oldDelegate.colors != colors;
}
