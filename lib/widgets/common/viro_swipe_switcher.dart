import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_motion.dart';

/// Contenu qui suit le swipe d'un carrousel : quand [index] change,
/// l'ancien contenu sort et le nouveau entre en glissant dans le sens du
/// swipe (vers la gauche si l'index monte), en fondu, et la hauteur suit
/// en douceur. « Réduire les animations » → bascule directe.
class ViroSwipeSwitcher extends StatefulWidget {
  const ViroSwipeSwitcher({
    super.key,
    required this.index,
    required this.child,
  });

  /// Page affichée : un changement déclenche la transition.
  final int index;
  final Widget child;

  @override
  State<ViroSwipeSwitcher> createState() => _ViroSwipeSwitcherState();
}

class _ViroSwipeSwitcherState extends State<ViroSwipeSwitcher> {
  /// +1 : on avance (contenu qui arrive par la droite), -1 : on recule.
  double _direction = 1;

  @override
  void didUpdateWidget(ViroSwipeSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != oldWidget.index) {
      _direction = widget.index > oldWidget.index ? 1 : -1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduced) return widget.child;
    const duration = ViroMotion.swipeSwitch;
    final currentKey = ValueKey<int>(widget.index);
    return ClipRect(
      child: AnimatedSize(
        duration: duration,
        curve: ViroMotion.enter,
        alignment: Alignment.topCenter,
        child: AnimatedSwitcher(
          duration: duration,
          switchInCurve: ViroMotion.enter,
          switchOutCurve: ViroMotion.exit,
          layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.topCenter,
            children: [...previous, ?current],
          ),
          transitionBuilder: (child, animation) {
            // Entrant : part du côté du swipe. Sortant (animation à rebours) :
            // file du côté opposé.
            final incoming = child.key == currentKey;
            final side = (incoming ? 1 : -1) *
                _direction *
                ViroMotion.swipeSwitchOffsetFraction;
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: Offset(side, 0),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            );
          },
          child: KeyedSubtree(key: currentKey, child: widget.child),
        ),
      ),
    );
  }
}
