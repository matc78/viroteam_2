import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_motion.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/utils/date_format_fr.dart';
import 'package:viro_team_v2/widgets/common/viro_count_badge.dart';
import 'package:viro_team_v2/widgets/common/viro_pressable.dart';
import 'package:viro_team_v2/widgets/common/viro_status_badge.dart';

/// En-tête du match au-dessus du terrain : titre, badge de remplissage,
/// date, sous-ligne (source de ma compo / soumission du collègue) et les
/// actions de mon onglet (effacer, compos enregistrées, enregistrer).
class LineupMatchHeader extends StatelessWidget {
  const LineupMatchHeader({
    super.key,
    required this.event,
    required this.filled,
    required this.hasLibero,
    required this.totalSlots,
    required this.showFilledBadge,
    required this.actionsEnabled,
    required this.clearEnabled,
    required this.savedCount,
    required this.subline,
    required this.reserveSubline,
    required this.onClear,
    required this.onSave,
    required this.onOpenSaved,
  });

  final ClubEvent event;

  /// Cases remplies (titulaires + libéro) / total de la formation.
  final int filled;
  final bool hasLibero;
  final int totalSlots;

  /// Rien à compter chez un collègue sans compo.
  final bool showFilledBadge;

  /// Actions de mon onglet : grisées et non cliquables chez un collègue.
  final bool actionsEnabled;

  /// Discret (gris) et inactif sur un terrain vide.
  final bool clearEnabled;
  final int savedCount;

  /// Sous-ligne sous la date (`null` = rien affiché).
  final String? subline;

  /// Avec des onglets, la ligne est toujours réservée (même vide) pour que
  /// les onglets restent en place.
  final bool reserveSubline;

  final VoidCallback? onClear;
  final VoidCallback onSave;
  final VoidCallback onOpenSaved;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final copy = AppCopy.lineup;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                event.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleLarge?.copyWith(
                  color: palette.brandText,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: ViroSpacing.xs),
              // Hauteur du badge gardée même sans badge : les onglets ne
              // bougent pas d'un onglet à l'autre.
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: ViroStatusBadge.compactHeight,
                ),
                child: Row(
                  children: [
                    if (showFilledBadge) ...[
                      ViroStatusBadge(
                        label: copy.filledBadge(
                          filled: filled,
                          hasLibero: hasLibero,
                          total: totalSlots,
                        ),
                        tone: filled == totalSlots
                            ? ViroStatusTone.success
                            : ViroStatusTone.neutral,
                        compact: true,
                      ),
                      const SizedBox(width: ViroSpacing.sm),
                    ],
                    Flexible(
                      child: Text(
                        formatEventDate(event.date),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (subline != null || reserveSubline) ...[
                const SizedBox(height: 2),
                AnimatedSwitcher(
                  duration: ViroMotion.standard,
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.centerLeft,
                    children: [...previous, ?current],
                  ),
                  child: Text(
                    subline ?? ' ',
                    key: ValueKey(subline),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: ViroSpacing.sm),
        // Actions de mon onglet : en fondu, place gardée pour que le titre
        // ne saute pas d'un onglet à l'autre.
        IgnorePointer(
          ignoring: !actionsEnabled,
          child: ExcludeSemantics(
            excluding: !actionsEnabled,
            child: AnimatedOpacity(
              opacity: actionsEnabled ? 1 : 0,
              duration: ViroMotion.standard,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ViroPressable(
                    onTap: clearEnabled ? onClear : null,
                    label: copy.clearTooltip,
                    floating: false,
                    child: SizedBox.square(
                      dimension: ViroSpacing.minTouchTarget,
                      child: Center(
                        child: ViroIcon(
                          ViroIcons.eraser,
                          color: clearEnabled
                              ? palette.textMuted
                              : palette.textMuted.withValues(alpha: 0.4),
                        ),
                      ),
                    ),
                  ),
                  LineupSavedLineupsButton(
                    count: savedCount,
                    onPressed: onOpenSaved,
                  ),
                  ViroPressable(
                    onTap: onSave,
                    label: copy.saveTooltip,
                    floating: false,
                    child: SizedBox.square(
                      dimension: ViroSpacing.minTouchTarget,
                      child: Center(
                        child: ViroIcon(
                          ViroIcons.lineupSave,
                          color: palette.accent,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Bouton icône « Compos enregistrées » avec compteur en pastille.
class LineupSavedLineupsButton extends StatelessWidget {
  const LineupSavedLineupsButton({
    super.key,
    required this.count,
    required this.onPressed,
  });

  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final label = AppCopy.lineup.savedLineupsAction;
    return ViroPressable(
      onTap: onPressed,
      label: count > 0 ? '$label, $count' : label,
      floating: false,
      child: SizedBox.square(
        dimension: ViroSpacing.minTouchTarget,
        child: Center(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              ViroIcon(ViroIcons.lineupSaved, color: palette.accent),
              if (count > 0)
                Positioned(
                  top: -6,
                  right: -8,
                  child: ExcludeSemantics(child: ViroCountBadge(count: count)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
