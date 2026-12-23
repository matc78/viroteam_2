import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/project_config.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/widgets/common/viro_status_badge.dart';

/// Titre « Version X.Y.Z », avec la pastille « Actuelle » sur la version
/// installée.
class ManualReleaseHeading extends StatelessWidget {
  const ManualReleaseHeading({super.key, required this.version});

  final String version;

  /// Libellé lu par les lecteurs d'écran pour [version].
  static String semanticLabelFor(String version) => [
    AppCopy.manual.releaseVersion(version),
    if (_isCurrent(version)) AppCopy.manual.currentRelease,
  ].join(', ');

  static bool _isCurrent(String version) =>
      version == ProjectConfig.appVersionName;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: ViroSpacing.sm,
      runSpacing: ViroSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          AppCopy.manual.releaseVersion(version),
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: context.viroPalette.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (_isCurrent(version))
          ViroStatusBadge(
            label: AppCopy.manual.currentRelease,
            tone: ViroStatusTone.info,
            compact: true,
          ),
      ],
    );
  }
}
