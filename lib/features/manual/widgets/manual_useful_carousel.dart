import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_manual.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/features/manual/models/manual_entry.dart';
import 'package:viro_team_v2/features/manual/widgets/manual_capture_frame.dart';
import 'package:viro_team_v2/widgets/common/viro_card.dart';

/// Carrousel « Les plus utiles » : vignette et titre de chaque fiche.
class ManualUsefulCarousel extends StatelessWidget {
  const ManualUsefulCarousel({
    super.key,
    required this.entries,
    required this.onTap,
  });

  final List<ManualEntry> entries;
  final ValueChanged<ManualEntry> onTap;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final entry in entries)
            Padding(
              padding: const EdgeInsets.only(right: ViroSpacing.sm),
              child: SizedBox(
                width: ViroManual.usefulCardWidth,
                child: ViroCard(
                  onTap: () => onTap(entry),
                  semanticLabel: entry.copy.title,
                  padding: const EdgeInsets.all(ViroSpacing.sm),
                  child: ExcludeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ManualCaptureThumb(
                          entry: entry,
                          width: ViroManual.usefulCardWidth,
                          height: ViroManual.usefulThumbHeight,
                        ),
                        const SizedBox(height: ViroSpacing.sm),
                        Text(
                          entry.copy.title,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: context.viroPalette.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
