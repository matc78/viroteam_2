import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_motion.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/config/viro_standings.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/widgets/common/viro_status_badge.dart';

/// Cadre de l'équipe du joueur dans le classement : bordure épaisse à la
/// couleur du club et halo qui respire quelques fois à l'ouverture, puis
/// reste allumé (fixe d'emblée si les animations système sont coupées).
class StandingMyTeamFrame extends StatefulWidget {
  const StandingMyTeamFrame({
    super.key,
    required this.color,
    required this.child,
  });

  /// Couleur du cadre (accent du club rendu lisible).
  final Color color;
  final Widget child;

  @override
  State<StandingMyTeamFrame> createState() => _StandingMyTeamFrameState();
}

class _StandingMyTeamFrameState extends State<StandingMyTeamFrame>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration:
        ViroMotion.standingsMyTeamPulse * ViroMotion.standingsMyTeamBreaths,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still) {
      _pulse.value = 1;
    } else if (!_pulse.isAnimating && _pulse.value == 0) {
      _pulse.forward();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  /// Intensité du halo (0..1) : respirations puis repos à mi-hauteur.
  double _glow(double t) {
    final wave = math.sin(math.pi * ViroMotion.standingsMyTeamBreaths * t);
    return ViroStandings.myTeamGlowRest +
        (1 - ViroStandings.myTeamGlowRest) * wave * wave;
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(ViroSpacing.cardRadius);
    return AnimatedBuilder(
      animation: _pulse,
      child: widget.child,
      builder: (context, child) {
        final glow = _glow(_pulse.value);
        return DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: widget.color,
              width: ViroStandings.myTeamBorderWidth,
            ),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: [
                BoxShadow(
                  color: widget.color.withValues(
                    alpha: ViroStandings.myTeamGlowAlpha * glow,
                  ),
                  blurRadius: ViroStandings.myTeamGlowBlur,
                  spreadRadius: ViroStandings.myTeamGlowSpread * glow,
                ),
              ],
            ),
            child: child,
          ),
        );
      },
    );
  }
}

/// Satellite « +n » des points pris depuis la référence de la semaine,
/// posé sur le coin de la tuile au-dessus de la colonne des points.
/// Décoratif : l'info est lue dans le libellé de la ligne.
class StandingPointsGainBadge extends StatelessWidget {
  const StandingPointsGainBadge({super.key, required this.gain});

  /// Points pris (> 0) ou retirés (< 0).
  final int gain;

  @override
  Widget build(BuildContext context) {
    // Fond opaque sous la pilule teintée : elle chevauche la bordure.
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.viroPalette.surfaceCard,
          borderRadius: BorderRadius.circular(ViroStandings.pointsGainRadius),
        ),
        child: ViroStatusBadge(
          label: AppCopy.standings.pointsGain(gain),
          tone: gain > 0 ? ViroStatusTone.success : ViroStatusTone.danger,
          compact: true,
        ),
      ),
    );
  }
}
