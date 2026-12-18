import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_motion.dart';

/// Arrivée d'un bloc : fondu et montée de [ViroMotion.entranceOffset],
/// décalée de [order] × [ViroMotion.entranceStagger].
///
/// Ne joue que si [play] est vrai au premier affichage ; une arrivée lancée
/// va à son terme même si [play] repasse à faux, et un bloc monté ensuite
/// (rafraîchissement, données tardives) s'affiche directement.
/// « Réduire les animations » → état final directement.
class ViroEntrance extends StatefulWidget {
  const ViroEntrance({
    super.key,
    required this.order,
    required this.play,
    required this.child,
  });

  /// Rang du bloc dans la cascade (0 = premier).
  final int order;
  final bool play;
  final Widget child;

  @override
  State<ViroEntrance> createState() => _ViroEntranceState();
}

class _ViroEntranceState extends State<ViroEntrance>
    with SingleTickerProviderStateMixin {
  late final Duration _delay = ViroMotion.entranceStagger * widget.order;
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _delay + ViroMotion.entranceDuration,
  );
  late final Animation<double> _progress = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      _delay.inMicroseconds /
          (_delay + ViroMotion.entranceDuration).inMicroseconds,
      1,
      curve: ViroMotion.enter,
    ),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.play && !reduced) {
      _controller.forward();
    } else {
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _progress,
      child: AnimatedBuilder(
        animation: _progress,
        builder: (context, child) => Transform.translate(
          offset: Offset(
            0,
            ViroMotion.entranceOffset * (1 - _progress.value),
          ),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}
