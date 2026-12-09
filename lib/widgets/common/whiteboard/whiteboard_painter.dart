import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_colors.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/models/whiteboard_data.dart';
import 'package:viro_team_v2/widgets/common/whiteboard/volley_court_painter.dart';

/// Proportions du tableau (largeur / hauteur) selon le fond : terrain de
/// volley 9 × 18 m (entier, filet au milieu), 9 × 9 m (demi, filet en haut)
/// ou carré pour le tableau blanc, zone libre comprise.
double whiteboardAspectRatio(WhiteboardCourt court) => switch (court) {
  WhiteboardCourt.full => 0.62,
  WhiteboardCourt.half => 1.0,
  WhiteboardCourt.blank => 1.0,
};

/// Couleurs du tableau résolues depuis la palette (clair / sombre).
class WhiteboardColors {
  const WhiteboardColors({
    required this.floor,
    required this.blank,
    required this.court,
    required this.lines,
    required this.net,
    required this.accentInk,
    required this.darkInk,
    required this.playerFill,
    required this.onPlayer,
    required this.handleFill,
  });

  /// Couleurs du tableau pour [palette].
  factory WhiteboardColors.of(ViroPalette palette) => WhiteboardColors(
    floor: palette.surfaceSubtle,
    blank: palette.surfaceCard,
    court: ViroColors.sportOrange.withValues(alpha: 0.16),
    lines: palette.textSecondary,
    net: palette.textPrimary,
    accentInk: palette.accent,
    darkInk: palette.textPrimary,
    playerFill: palette.accentFill,
    onPlayer: palette.onAccent,
    handleFill: palette.surfaceCard,
  );

  final Color floor;
  final Color blank;
  final Color court;
  final Color lines;
  final Color net;
  final Color accentInk;
  final Color darkInk;
  final Color playerFill;
  final Color onPlayer;

  /// Fond des poignées d'une flèche sélectionnée (contour [accentInk]).
  final Color handleFill;

  /// Couleur d'un trait.
  Color ink(WhiteboardInk ink) => switch (ink) {
    WhiteboardInk.accent => accentInk,
    WhiteboardInk.red => ViroColors.error,
    WhiteboardInk.dark => darkInk,
  };
}

/// Dessine le terrain de volley, les traits et les jetons d'un
/// [WhiteboardData] (édition et miniature partagent ce painter).
class WhiteboardPainter extends CustomPainter {
  WhiteboardPainter({
    required this.data,
    required this.colors,
    this.pending,
    this.textScale = 1,
    this.selectedStroke,
  });

  final WhiteboardData data;
  final WhiteboardColors colors;

  /// Trait en cours de tracé (pas encore dans [data]).
  final WhiteboardStroke? pending;

  /// Échelle des numéros de jetons (miniature plus petite).
  final double textScale;

  /// Index de la flèche sélectionnée : poignées sur ses extrémités.
  final int? selectedStroke;

  /// Rayon d'un jeton, relatif à la largeur du tableau.
  static const double tokenRadiusRatio = 0.045;

  @override
  void paint(Canvas canvas, Size size) {
    paintVolleyCourt(canvas, size, court: data.court, colors: colors);
    for (final stroke in data.strokes) {
      _paintStroke(canvas, size, stroke);
    }
    if (pending != null) _paintStroke(canvas, size, pending!);
    for (final token in data.tokens) {
      _paintToken(canvas, size, token);
    }
    _paintSelectionHandles(canvas, size);
  }

  /// Poignées rondes sur les extrémités de la flèche sélectionnée (mêmes
  /// proportions que le portail).
  void _paintSelectionHandles(Canvas canvas, Size size) {
    final index = selectedStroke;
    if (index == null || index < 0 || index >= data.strokes.length) return;
    final stroke = data.strokes[index];
    if (stroke.points.length < 2) return;
    final radius = size.width * 0.014;
    final fill = Paint()..color = colors.handleFill;
    final outline = Paint()
      ..color = colors.accentInk
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1, size.width * 0.004);
    for (final point in [stroke.points.first, stroke.points.last]) {
      final center = Offset(point.x * size.width, point.y * size.height);
      canvas
        ..drawCircle(center, radius, fill)
        ..drawCircle(center, radius, outline);
    }
  }

  void _paintStroke(Canvas canvas, Size size, WhiteboardStroke stroke) {
    if (stroke.points.length < 2) return;
    final paint = Paint()
      ..color = colors.ink(stroke.ink)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2, size.width * 0.01)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final points = [
      for (final p in stroke.points)
        Offset(p.x * size.width, p.y * size.height),
    ];

    if (stroke.kind == WhiteboardStrokeKind.arrow) {
      final start = points.first;
      final end = points.last;
      canvas.drawLine(start, end, paint);
      _paintArrowHead(canvas, start, end, paint, size.width * 0.045);
      return;
    }
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    canvas.drawPath(path, paint);
  }

  void _paintArrowHead(
    Canvas canvas,
    Offset start,
    Offset end,
    Paint paint,
    double length,
  ) {
    final angle = math.atan2(end.dy - start.dy, end.dx - start.dx);
    const spread = math.pi / 7;
    for (final side in [-spread, spread]) {
      final tip = Offset(
        end.dx - length * math.cos(angle + side),
        end.dy - length * math.sin(angle + side),
      );
      canvas.drawLine(end, tip, paint);
    }
  }

  void _paintToken(Canvas canvas, Size size, WhiteboardToken token) {
    final center = Offset(
      token.position.x * size.width,
      token.position.y * size.height,
    );
    final radius = size.width * tokenRadiusRatio;
    if (token.kind == WhiteboardTokenKind.ball) {
      _paintBall(canvas, center, radius);
      return;
    }
    final isOpponent = token.kind == WhiteboardTokenKind.opponent;
    final fill = isOpponent ? ViroColors.error : colors.playerFill;
    final onFill = isOpponent ? ViroColors.white : colors.onPlayer;
    canvas.drawCircle(center, radius, Paint()..color = fill);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = colors.net.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, radius * 0.12),
    );
    if (token.label.isEmpty) return;
    final text = TextPainter(
      text: TextSpan(
        text: token.label,
        style: TextStyle(
          color: onFill,
          fontSize: radius * 1.05 * textScale,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(canvas, center - Offset(text.width / 2, text.height / 2));
  }

  /// Dessine le jeton ballon avec la même icône volleyball que la barre d'outils.
  void _paintBall(Canvas canvas, Offset center, double radius) {
    canvas.drawCircle(center, radius, Paint()..color = ViroColors.white);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = colors.net.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, radius * 0.12),
    );
    final icon = ViroIcons.boardBall;
    final glyph = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontSize: radius * 1.55,
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          color: colors.darkInk,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    glyph.paint(canvas, center - Offset(glyph.width / 2, glyph.height / 2));
  }

  @override
  bool shouldRepaint(covariant WhiteboardPainter oldDelegate) =>
      oldDelegate.data != data ||
      oldDelegate.pending != pending ||
      oldDelegate.selectedStroke != selectedStroke ||
      oldDelegate.colors.floor != colors.floor ||
      oldDelegate.colors.accentInk != colors.accentInk;
}
