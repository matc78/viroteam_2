import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_manual.dart';
import 'package:viro_team_v2/config/viro_motion.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/manual/models/manual_entry.dart';
import 'package:viro_team_v2/features/manual/widgets/manual_capture_frame.dart';

/// Étapes d'une fiche : captures à faire glisser, texte de l'étape dessous,
/// puis flèches et points de position (masqués s'il n'y a qu'une étape).
class ManualStepSlideshow extends StatefulWidget {
  const ManualStepSlideshow({super.key, required this.entry});

  final ManualEntry entry;

  @override
  State<ManualStepSlideshow> createState() => _ManualStepSlideshowState();
}

class _ManualStepSlideshowState extends State<ManualStepSlideshow> {
  final _controller = PageController(
    viewportFraction: ViroManual.slideFraction,
  );
  int _step = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goTo(int step) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpToPage(step);
      return;
    }
    unawaited(
      _controller.animateToPage(
        step,
        duration: ViroMotion.modal,
        curve: ViroMotion.enter,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final steps = entry.copy.steps;
    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final slideWidth =
                constraints.maxWidth * ViroManual.slideFraction -
                ViroSpacing.md;
            return SizedBox(
              height: math.min(
                slideWidth / ViroManual.captureAspectRatio,
                MediaQuery.sizeOf(context).height *
                    ViroManual.slideMaxHeightFraction,
              ),
              child: PageView.builder(
                controller: _controller,
                itemCount: steps.length,
                onPageChanged: (step) => setState(() => _step = step),
                itemBuilder: (context, index) =>
                    _Slide(entry: entry, index: index, active: index == _step),
              ),
            );
          },
        ),
        const SizedBox(height: ViroSpacing.md),
        // Déjà lu comme libellé de la capture.
        ExcludeSemantics(
          child: _StepText(number: _step + 1, text: steps[_step]),
        ),
        if (steps.length > 1) ...[
          const SizedBox(height: ViroSpacing.sm),
          _StepControls(step: _step, total: steps.length, onGoTo: _goTo),
        ],
      ],
    );
  }
}

class _Slide extends StatelessWidget {
  const _Slide({
    required this.entry,
    required this.index,
    required this.active,
  });

  final ManualEntry entry;
  final int index;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      excluding: !active,
      child: AnimatedOpacity(
        opacity: active ? 1 : ViroManual.slideInactiveOpacity,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : ViroMotion.standard,
        child: Center(
          child: ManualCaptureFrame(
            asset: entry.imageAsset(index),
            highlight: entry.highlights[index],
            semanticLabel: entry.copy.steps[index],
          ),
        ),
      ),
    );
  }
}

class _StepText extends StatelessWidget {
  const _StepText({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          constraints: const BoxConstraints(
            minWidth: ViroManual.stepNumberSize,
            minHeight: ViroManual.stepNumberSize,
          ),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: palette.accentFill,
            shape: BoxShape.circle,
          ),
          child: Text(
            '$number',
            textScaler: TextScaler.noScaling,
            style: theme.labelLarge?.copyWith(
              color: palette.onAccent,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: ViroSpacing.sm),
        Expanded(
          child: Text(
            text,
            style: theme.bodyLarge?.copyWith(color: palette.textPrimary),
          ),
        ),
      ],
    );
  }
}

class _StepControls extends StatelessWidget {
  const _StepControls({
    required this.step,
    required this.total,
    required this.onGoTo,
  });

  final int step;
  final int total;
  final ValueChanged<int> onGoTo;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final copy = AppCopy.manual;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _arrow(
          visible: step > 0,
          icon: ViroIcons.chevronLeft,
          tooltip: copy.previousStep,
          onPressed: () => onGoTo(step - 1),
        ),
        Semantics(
          label: copy.stepPosition(step + 1, total),
          liveRegion: true,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < total; i++)
                Container(
                  width: ViroManual.dotSize,
                  height: ViroManual.dotSize,
                  margin: const EdgeInsets.symmetric(
                    horizontal: ViroSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i == step ? palette.accent : palette.borderStrong,
                  ),
                ),
            ],
          ),
        ),
        _arrow(
          visible: step < total - 1,
          icon: ViroIcons.chevronRight,
          tooltip: copy.nextStep,
          onPressed: () => onGoTo(step + 1),
        ),
      ],
    );
  }

  /// Flèche, ou sa place vide : les points restent centrés.
  Widget _arrow({
    required bool visible,
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) => SizedBox.square(
    dimension: ViroSpacing.minTouchTarget,
    child: visible
        ? IconButton(
            tooltip: tooltip,
            icon: ViroIcon(icon),
            onPressed: onPressed,
          )
        : null,
  );
}
