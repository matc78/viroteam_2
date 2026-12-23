import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_manual.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/features/manual/widgets/manual_release_heading.dart';
import 'package:viro_team_v2/models/app_release.dart';
import 'package:viro_team_v2/widgets/common/viro_card.dart';

/// Version de l'app et toutes ses nouveautés.
class AppReleaseListTile extends StatelessWidget {
  const AppReleaseListTile({super.key, required this.release});

  final AppRelease release;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final style = Theme.of(
      context,
    ).textTheme.bodyMedium?.copyWith(color: palette.textPrimary);
    return ViroCard(
      margin: const EdgeInsets.only(bottom: ViroSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ManualReleaseHeading(version: release.version),
          for (final change in release.changes)
            Padding(
              padding: const EdgeInsets.only(top: ViroSpacing.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  _Bullet(style: style),
                  const SizedBox(width: ViroSpacing.sm),
                  Expanded(child: Text(change, style: style)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Puce centrée sur la première ligne du texte, à toute taille de caractères.
class _Bullet extends StatelessWidget {
  const _Bullet({required this.style});

  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: Container(
          width: ViroManual.releaseBulletSize,
          height: ViroManual.releaseBulletSize,
          decoration: BoxDecoration(
            color: context.viroPalette.accent,
            shape: BoxShape.circle,
          ),
        ),
      ),
      style: style,
    );
  }
}
