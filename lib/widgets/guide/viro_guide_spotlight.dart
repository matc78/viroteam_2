import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Voile plein écran percé d'un trou arrondi : les taps dans
/// [tapArea] traversent vers l'écran dessous, partout ailleurs ils sont
/// absorbés.
class ViroGuideSpotlight extends LeafRenderObjectWidget {
  const ViroGuideSpotlight({
    super.key,
    required this.hole,
    required this.radius,
    required this.color,
    required this.tapArea,
  });

  /// Zone découpée (coordonnées locales du voile), `null` = voile plein.
  final Rect? hole;
  final double radius;
  final Color color;

  /// Zone cliquable : la cible seule, sans la marge du trou ; `null` = rien.
  final Rect? tapArea;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderSpotlight(
    hole: hole,
    radius: radius,
    color: color,
    tapArea: tapArea,
  );

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderSpotlight)
      ..hole = hole
      ..radius = radius
      ..color = color
      ..tapArea = tapArea;
  }
}

class _RenderSpotlight extends RenderBox {
  _RenderSpotlight({
    required Rect? hole,
    required double radius,
    required Color color,
    required this.tapArea,
  }) : _hole = hole,
       _radius = radius,
       _color = color;

  /// Lu au seul test de tap : pas de repeinture à prévoir.
  Rect? tapArea;

  Rect? _hole;
  set hole(Rect? value) {
    if (value == _hole) return;
    _hole = value;
    markNeedsPaint();
  }

  double _radius;
  set radius(double value) {
    if (value == _radius) return;
    _radius = value;
    markNeedsPaint();
  }

  Color _color;
  set color(Color value) {
    if (value == _color) return;
    _color = value;
    markNeedsPaint();
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!size.contains(position)) return false;
    // Sur la cible : on laisse passer vers l'écran réel.
    if (tapArea?.contains(position) ?? false) return false;
    result.add(BoxHitTestEntry(this, position));
    return true;
  }

  @override
  bool hitTestSelf(Offset position) => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    final canvas = context.canvas;
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(offset & size);
    final hole = _hole;
    if (hole != null) {
      path.addRRect(
        RRect.fromRectAndRadius(hole.shift(offset), Radius.circular(_radius)),
      );
    }
    canvas.drawPath(path, Paint()..color = _color);
  }
}
