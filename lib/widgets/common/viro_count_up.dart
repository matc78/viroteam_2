import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_motion.dart';

/// Nombre qui compte de 0 jusqu'à [value] (après [ViroMotion.countUpDelay],
/// sur [ViroMotion.countUpDuration]) puis reste fixe. Recompte quand
/// [value] change ; « réduire les animations » → valeur finale directement.
class ViroCountUp extends StatefulWidget {
  const ViroCountUp({
    super.key,
    required this.value,
    this.suffix = '',
    this.style,
    this.textAlign,
  });

  final int value;

  /// Texte collé après le nombre (« e », «  % »).
  final String suffix;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  State<ViroCountUp> createState() => _ViroCountUpState();
}

class _ViroCountUpState extends State<ViroCountUp>
    with SingleTickerProviderStateMixin {
  static final Duration _total =
      ViroMotion.countUpDelay + ViroMotion.countUpDuration;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _total,
  );
  late final Animation<double> _progress = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      ViroMotion.countUpDelay.inMicroseconds / _total.inMicroseconds,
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
    _run();
  }

  @override
  void didUpdateWidget(ViroCountUp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) _run();
  }

  void _run() {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _progress,
      builder: (context, _) => Text(
        '${(widget.value * _progress.value).round()}${widget.suffix}',
        style: widget.style,
        textAlign: widget.textAlign,
      ),
    );
  }
}
