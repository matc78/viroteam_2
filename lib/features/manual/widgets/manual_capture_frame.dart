import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_colors.dart';
import 'package:viro_team_v2/config/viro_manual.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/features/manual/models/manual_entry.dart';

/// Capture entière dans un cadre arrondi façon téléphone, avec la zone à
/// toucher dessinée par-dessus. [semanticLabel] nul : image décorative.
class ManualCaptureFrame extends StatelessWidget {
  const ManualCaptureFrame({
    super.key,
    required this.asset,
    this.highlight,
    this.semanticLabel,
  });

  final String asset;
  final ManualHighlight? highlight;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final zone = highlight;
    return AspectRatio(
      aspectRatio: ViroManual.captureAspectRatio,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(ViroManual.captureRadius),
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(ViroManual.captureRadius),
          border: Border.all(
            color: context.viroPalette.borderStrong,
            width: ViroManual.captureBorder,
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) => Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                asset,
                fit: BoxFit.cover,
                cacheWidth: ViroManual.captureDecodeWidth,
                semanticLabel: semanticLabel,
                excludeFromSemantics: semanticLabel == null,
              ),
              if (zone != null)
                Positioned(
                  left: zone.left * constraints.maxWidth,
                  top: zone.top * constraints.maxHeight,
                  width: zone.width * constraints.maxWidth,
                  height: zone.height * constraints.maxHeight,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(
                        ViroManual.highlightRadius,
                      ),
                      border: Border.all(
                        color: ViroColors.warning,
                        width: ViroManual.highlightBorder,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Vignette décorative d'une fiche : première capture, cadrée sur la zone à
/// toucher.
class ManualCaptureThumb extends StatelessWidget {
  const ManualCaptureThumb({
    super.key,
    required this.entry,
    required this.width,
    required this.height,
  });

  final ManualEntry entry;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final zone = entry.highlights[0];
    final centerY = zone == null ? 0.0 : zone.top + zone.height / 2;
    return ClipRRect(
      borderRadius: BorderRadius.circular(ViroManual.highlightRadius),
      child: Image.asset(
        entry.imageAsset(0),
        width: width,
        height: height,
        fit: BoxFit.cover,
        alignment: Alignment(0, centerY * 2 - 1),
        cacheWidth: (width * MediaQuery.devicePixelRatioOf(context)).round(),
        excludeFromSemantics: true,
      ),
    );
  }
}
