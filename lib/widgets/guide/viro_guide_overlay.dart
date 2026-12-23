import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_guide.dart';
import 'package:viro_team_v2/config/viro_motion.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/widgets/guide/viro_guide_spotlight.dart';

/// Overlay de guide : voile percé autour de la cible ([hole], coordonnées de
/// l'overlay), bulle d'explication et barre de sortie. Les textes viennent
/// de l'appelant (la brique ne lit pas `AppCopy`).
class ViroGuideOverlay extends StatelessWidget {
  const ViroGuideOverlay({
    super.key,
    required this.hole,
    required this.title,
    required this.body,
    required this.skipLabel,
    required this.exitLabel,
    required this.onSkipStep,
    required this.onExit,
    required this.stepIndex,
    required this.stepCount,
    this.primaryLabel,
    this.onPrimary,
    this.contextLabel,
    this.holeInteractive = true,
  });

  /// Cible à découper, `null` : bulle centrée sans découpe.
  final Rect? hole;
  final String title;
  final String body;
  final String skipLabel;
  final String exitLabel;
  final VoidCallback onSkipStep;
  final VoidCallback onExit;

  /// Position de l'étape (1-based) et nombre d'étapes, pour la progression.
  final int stepIndex;
  final int stepCount;

  /// Bouton de la bulle (étapes explicatives : « Suivant », « C'est parti »).
  final String? primaryLabel;
  final VoidCallback? onPrimary;

  /// Contexte affiché à côté de la progression (ex. le club du guide).
  final String? contextLabel;

  /// `false` : la cible est seulement montrée, ses taps sont bloqués (étape à
  /// lire, qui avance par le bouton de la bulle).
  final bool holeInteractive;

  /// `true` si la barre de sortie doit glisser en haut : la cible occupe le
  /// bas de l'écran (barre des clubs, bouton Enregistrer…).
  static bool exitBarOnTop(Rect? hole, Size size) =>
      hole != null && hole.bottom > size.height - ViroGuide.exitBarZone;

  @override
  Widget build(BuildContext context) {
    final paddedHole = hole?.inflate(ViroGuide.holePadding);
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        return Stack(
          children: [
            Positioned.fill(
              child: ViroGuideSpotlight(
                hole: paddedHole,
                tapArea: holeInteractive ? hole : null,
                radius: ViroGuide.holeRadius,
                color: ViroGuide.scrimColor.withValues(
                  alpha: ViroGuide.scrimOpacity,
                ),
              ),
            ),
            _positionedBubble(context, size, paddedHole),
            // La barre ne couvre jamais la cible : elle glisse en haut quand
            // la cible est en bas. Hors de la barre, les taps traversent.
            Positioned.fill(
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(ViroSpacing.md),
                  child: AnimatedAlign(
                    alignment: exitBarOnTop(paddedHole, size)
                        ? Alignment.topCenter
                        : Alignment.bottomCenter,
                    duration: ViroMotion.standard,
                    curve: ViroMotion.enter,
                    child: _ExitBar(overlay: this),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _positionedBubble(BuildContext context, Size size, Rect? target) {
    final bubble = _GuideBubble(overlay: this);
    final width = (size.width - 2 * ViroSpacing.md).clamp(
      0.0,
      ViroGuide.bubbleMaxWidth,
    );
    final left = (size.width - width) / 2;
    if (target == null) {
      return Positioned(
        left: left,
        width: width,
        top: 0,
        bottom: 0,
        child: Center(child: bubble),
      );
    }
    // Au-dessous de la cible si elle est dans la moitié haute, sinon au-dessus.
    final below = target.center.dy < size.height / 2;
    final exitOnTop = exitBarOnTop(target, size);
    final room = below
        ? size.height - target.bottom - (exitOnTop ? 0 : ViroGuide.exitBarZone)
        : target.top - (exitOnTop ? ViroGuide.exitBarZone : 0);
    // Grand bloc à lire (accueil…) : la bulle passe dessus plutôt que de
    // sortir de l'écran avec son bouton.
    if (!holeInteractive && room < ViroGuide.bubbleMinRoom) {
      return Positioned(
        left: left,
        width: width,
        bottom: ViroGuide.exitBarZone,
        child: bubble,
      );
    }
    if (below) {
      return Positioned(
        left: left,
        width: width,
        top: target.bottom + ViroSpacing.md,
        child: bubble,
      );
    }
    return Positioned(
      left: left,
      width: width,
      bottom: size.height - target.top + ViroSpacing.md,
      child: bubble,
    );
  }
}

class _GuideBubble extends StatelessWidget {
  const _GuideBubble({required this.overlay});

  final ViroGuideOverlay overlay;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      liveRegion: true,
      container: true,
      child: Material(
        color: palette.surfaceCard,
        borderRadius: BorderRadius.circular(ViroSpacing.cardRadius),
        elevation: 6,
        child: Padding(
          padding: const EdgeInsets.all(ViroSpacing.cardPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                [
                  '${overlay.stepIndex} / ${overlay.stepCount}',
                  if (overlay.contextLabel case final label?
                      when label.isNotEmpty)
                    label,
                ].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(color: palette.textMuted),
              ),
              const SizedBox(height: ViroSpacing.xs),
              Text(
                overlay.title,
                style: textTheme.titleMedium?.copyWith(
                  color: palette.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: ViroSpacing.xs),
              Text(
                overlay.body,
                style: textTheme.bodyMedium?.copyWith(
                  color: palette.textSecondary,
                ),
              ),
              if (overlay.primaryLabel != null &&
                  overlay.onPrimary != null) ...[
                const SizedBox(height: ViroSpacing.md),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton(
                    onPressed: overlay.onPrimary,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(
                        ViroSpacing.minTouchTarget,
                        ViroSpacing.minTouchTarget,
                      ),
                    ),
                    child: Text(overlay.primaryLabel!),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ExitBar extends StatelessWidget {
  const _ExitBar({required this.overlay});

  final ViroGuideOverlay overlay;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final style = TextButton.styleFrom(
      foregroundColor: palette.textPrimary,
      backgroundColor: palette.surfaceCard,
      minimumSize: const Size(
        ViroSpacing.minTouchTarget,
        ViroSpacing.minTouchTarget,
      ),
      padding: const EdgeInsets.symmetric(horizontal: ViroSpacing.md),
    );
    // Grand texte : les libellés rétrécissent au lieu de déborder.
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: TextButton(
              onPressed: overlay.onExit,
              style: style,
              child: Text(overlay.exitLabel),
            ),
          ),
        ),
        const SizedBox(width: ViroSpacing.sm),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: TextButton(
              onPressed: overlay.onSkipStep,
              style: style,
              child: Text(overlay.skipLabel),
            ),
          ),
        ),
      ],
    );
  }
}
