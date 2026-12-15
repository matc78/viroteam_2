import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_club_showcase.dart';
import 'package:viro_team_v2/config/viro_haptics.dart';
import 'package:viro_team_v2/config/viro_motion.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/utils/locker_scopes.dart';
import 'package:viro_team_v2/widgets/common/viro_pressable.dart';

/// Libellé d'une puce du vestiaire (« Seniors M », « U11 M · coach », « Club »).
String lockerScopeLabel(LockerScope scope) => switch (scope.kind) {
      LockerScopeKind.club => AppCopy.clubLocker.clubScopeLabel,
      LockerScopeKind.coachedTeam =>
        AppCopy.clubLocker.coachScopeLabel(scope.teamName),
      LockerScopeKind.playedTeam => scope.teamName,
    };

/// Périmètre sans la mention coach, pour le sous-titre d'un classement.
String lockerScopeShortLabel(LockerScope scope) =>
    scope.kind == LockerScopeKind.club
        ? AppCopy.clubLocker.clubScopeLabel
        : scope.teamName;

/// Sélecteur segmenté des périmètres du vestiaire : piste douce, segment
/// choisi en surface claire. Au-delà de trois puces, la piste défile.
class LockerScopeSelector extends StatelessWidget {
  const LockerScopeSelector({
    super.key,
    required this.scopes,
    required this.selectedId,
    required this.onSelected,
  });

  final List<LockerScope> scopes;
  final String selectedId;
  final ValueChanged<String> onSelected;

  /// Nombre de puces au-delà duquel la piste défile au lieu de se partager.
  static const int maxFittingScopes = 3;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final segments = [
      for (final scope in scopes)
        _ScopeSegment(
          label: lockerScopeLabel(scope),
          selected: scope.id == selectedId,
          onTap: () {
            if (scope.id == selectedId) return;
            ViroHaptics.selection();
            onSelected(scope.id);
          },
        ),
    ];
    final fits = scopes.length <= maxFittingScopes;

    return Container(
      padding: const EdgeInsets.all(ViroSpacing.xs),
      decoration: BoxDecoration(
        color: palette.surfaceSubtle,
        borderRadius:
            BorderRadius.circular(ViroClubShowcase.segmentTrackRadius),
      ),
      child: fits
          ? Row(
              children: [
                for (final (index, segment) in segments.indexed) ...[
                  if (index > 0) const SizedBox(width: ViroSpacing.xs),
                  Expanded(child: segment),
                ],
              ],
            )
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final (index, segment) in segments.indexed) ...[
                    if (index > 0) const SizedBox(width: ViroSpacing.xs),
                    segment,
                  ],
                ],
              ),
            ),
    );
  }
}

class _ScopeSegment extends StatelessWidget {
  const _ScopeSegment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final radius = BorderRadius.circular(ViroClubShowcase.segmentRadius);
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: ViroPressable(
        onTap: onTap,
        floating: false,
        borderRadius: radius,
        label: label,
        child: ExcludeSemantics(
          child: AnimatedContainer(
            duration: ViroMotion.standard,
            curve: ViroMotion.enter,
            height: ViroClubShowcase.segmentHeight,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: ViroSpacing.sm + 4),
            decoration: BoxDecoration(
              color: selected ? palette.surfaceCard : Colors.transparent,
              borderRadius: radius,
              boxShadow: selected
                  ? ViroMotion.cardShadow(palette, elevated: false)
                  : null,
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontSize: ViroClubShowcase.segmentLabelSize,
                    fontWeight: FontWeight.w700,
                    color:
                        selected ? palette.textPrimary : palette.textSecondary,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}
