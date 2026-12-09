import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:viro_team_v2/models/whiteboard_data.dart';
import 'package:viro_team_v2/widgets/common/whiteboard/whiteboard_painter.dart';

/// Rectangle du terrain de volley dans le tableau (marges 10 % en largeur,
/// haut à 8 % pour [WhiteboardCourt.half] sinon 6 %, bas à 6 %).
Rect volleyCourtRect(Size size, WhiteboardCourt court) {
  final marginX = size.width * 0.1;
  final marginY = size.height * 0.06;
  return Rect.fromLTRB(
    marginX,
    court == WhiteboardCourt.half ? size.height * 0.08 : marginY,
    size.width - marginX,
    size.height - marginY,
  );
}

/// Dessine le fond et le tracé du terrain de volley (plein, demi ou blanc)
/// avec les mêmes proportions et le même ordre que le tableau d'entraînement.
void paintVolleyCourt(
  Canvas canvas,
  Size size, {
  required WhiteboardCourt court,
  required WhiteboardColors colors,
}) {
  final background = court == WhiteboardCourt.blank
      ? colors.blank
      : colors.floor;
  canvas.drawRect(Offset.zero & size, Paint()..color = background);
  if (court == WhiteboardCourt.blank) return;

  final marginX = size.width * 0.1;
  final courtRect = volleyCourtRect(size, court);
  canvas.drawRect(courtRect, Paint()..color = colors.court);

  final line = Paint()
    ..color = colors.lines
    ..style = PaintingStyle.stroke
    ..strokeWidth = math.max(1, size.width * 0.006);
  canvas.drawRect(courtRect, line);

  final net = Paint()
    ..color = colors.net
    ..strokeWidth = math.max(2, size.width * 0.012)
    ..strokeCap = StrokeCap.round;

  if (court == WhiteboardCourt.full) {
    // 18 m de long : filet au milieu, lignes des 3 m de part et d'autre.
    final netY = courtRect.center.dy;
    final attack = courtRect.height * 3 / 18;
    for (final y in [netY - attack, netY + attack]) {
      canvas.drawLine(
        Offset(courtRect.left, y),
        Offset(courtRect.right, y),
        line,
      );
    }
    canvas.drawLine(
      Offset(courtRect.left - marginX * 0.4, netY),
      Offset(courtRect.right + marginX * 0.4, netY),
      net,
    );
  } else {
    // 9 m : filet en haut, ligne des 3 m.
    final attackY = courtRect.top + courtRect.height * 3 / 9;
    canvas.drawLine(
      Offset(courtRect.left, attackY),
      Offset(courtRect.right, attackY),
      line,
    );
    canvas.drawLine(
      Offset(courtRect.left - marginX * 0.4, courtRect.top),
      Offset(courtRect.right + marginX * 0.4, courtRect.top),
      net,
    );
  }
}
