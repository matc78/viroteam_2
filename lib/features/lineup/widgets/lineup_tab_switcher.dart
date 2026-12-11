import 'package:flutter/material.dart';

import 'package:viro_team_v2/config/viro_motion.dart';

/// Transition entre les onglets des coachs : fondu et léger glissement dans
/// le sens du changement (onglet de droite → arrive par la droite).
///
/// [index] est la position de l'onglet affiché ; un changement d'[index]
/// déclenche la transition. [child] doit porter une clé propre à l'onglet.
class LineupTabSwitcher extends StatefulWidget {
  const LineupTabSwitcher({
    super.key,
    required this.index,
    required this.child,
  });

  final int index;
  final Widget child;

  @override
  State<LineupTabSwitcher> createState() => _LineupTabSwitcherState();
}

class _LineupTabSwitcherState extends State<LineupTabSwitcher> {
  /// Fraction de largeur parcourue par le glissement.
  static const double _slideFraction = 0.08;

  /// 1 : vers un onglet à droite, -1 : vers la gauche.
  double _direction = 1;

  @override
  void didUpdateWidget(LineupTabSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != oldWidget.index) {
      _direction = widget.index > oldWidget.index ? 1 : -1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentKey = widget.child.key;
    return AnimatedSwitcher(
      duration: ViroMotion.drillIn,
      switchInCurve: ViroMotion.enter,
      switchOutCurve: ViroMotion.exit,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topCenter,
        children: [...previous, ?current],
      ),
      transitionBuilder: (child, animation) {
        // L'entrant arrive du côté du nouvel onglet, le sortant part à
        // l'opposé (son animation se joue à l'envers).
        final incoming = child.key == currentKey;
        final from = Offset(
          (incoming ? _direction : -_direction) * _slideFraction,
          0,
        );
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween(begin: from, end: Offset.zero).animate(animation),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}
