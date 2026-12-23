import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_manual.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/manual/widgets/manual_release_heading.dart';
import 'package:viro_team_v2/models/app_release.dart';
import 'package:viro_team_v2/widgets/common/viro_card.dart';
import 'package:viro_team_v2/widgets/common/viro_new_dot.dart';

/// Carrousel « Quoi de neuf » : une carte par version, dans l'ordre de
/// [releases]. Pastille sur la première si [hasUnseen].
class ManualReleaseCarousel extends StatelessWidget {
  const ManualReleaseCarousel({
    super.key,
    required this.releases,
    required this.hasUnseen,
    required this.onTap,
  });

  final List<AppRelease> releases;

  /// Nouveautés de la version la plus récente pas encore vues.
  final bool hasUnseen;
  final ValueChanged<AppRelease> onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: ViroSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppCopy.manual.releasesTitle,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: context.viroPalette.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: ViroSpacing.sm),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            // Cartes de même hauteur, quelle que soit la longueur du texte.
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, release) in releases.indexed)
                    Padding(
                      padding: const EdgeInsets.only(right: ViroSpacing.sm),
                      child: SizedBox(
                        width: ViroManual.releaseCardWidth,
                        child: ViroNewDot(
                          visible: hasUnseen && index == 0,
                          child: _ReleaseCard(
                            release: release,
                            onTap: () => onTap(release),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReleaseCard extends StatelessWidget {
  const _ReleaseCard({required this.release, required this.onTap});

  final AppRelease release;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final count = AppCopy.manual.releaseChangeCount(release.changes.length);
    final highlight = release.changes.firstOrNull ?? '';
    return ViroCard(
      onTap: onTap,
      padding: const EdgeInsets.all(ViroSpacing.md),
      semanticLabel: [
        ManualReleaseHeading.semanticLabelFor(release.version),
        highlight,
        count,
      ].join(', '),
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ManualReleaseHeading(version: release.version),
            const SizedBox(height: ViroSpacing.sm),
            Text(
              highlight,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: theme.bodyMedium?.copyWith(color: palette.textSecondary),
            ),
            const SizedBox(height: ViroSpacing.sm),
            Text(
              count,
              style: theme.bodySmall?.copyWith(
                color: palette.accent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
