import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_colors.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/models/match_lineup.dart';
import 'package:viro_team_v2/widgets/common/viro_avatar_stack.dart';
import 'package:viro_team_v2/widgets/common/viro_card.dart';
import 'package:viro_team_v2/widgets/common/viro_pressable.dart';
import 'package:viro_team_v2/widgets/common/viro_status_badge.dart';

/// Tuile d’une compo enregistrée : mini-terrain, nom, initiales, alertes,
/// corbeille (ou confirmation inline).
class MatchLineupListTile extends StatelessWidget {
  const MatchLineupListTile({
    super.key,
    required this.lineup,
    required this.avatars,
    required this.warnings,
    required this.onLoad,
    required this.onDelete,
    required this.confirmingDelete,
    required this.onCancelDelete,
    required this.onConfirmDelete,
  });

  /// Compo affichée (nom + emplacements pour le mini-terrain).
  final SavedLineup lineup;

  /// Initiales déjà résolues (ordre terrain puis libéro).
  final List<ViroAvatarStackItem> avatars;

  /// Compteurs d’alertes affichés en badges si > 0.
  final ({int unavailable, int unconfirmed}) warnings;

  /// Charge la compo sur le match courant.
  final VoidCallback onLoad;

  /// Demande la confirmation de suppression.
  final VoidCallback onDelete;

  /// Affiche le bandeau Annuler / Supprimer à la place du contenu.
  final bool confirmingDelete;

  /// Annule la confirmation.
  final VoidCallback onCancelDelete;

  /// Confirme la suppression définitive.
  final VoidCallback onConfirmDelete;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final copy = AppCopy.lineup;
    // Libellé porté par la carte seule (pas la pile ni le titre / badges).
    final cardLabel = copy.avatarsSemantics(
      name: lineup.name,
      unavailable: warnings.unavailable,
      unconfirmed: warnings.unconfirmed,
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: ViroSpacing.sm),
      child: ViroCard(
        onTap: confirmingDelete ? null : onLoad,
        padding: const EdgeInsets.all(ViroSpacing.sm + 4),
        semanticLabel: cardLabel,
        child: confirmingDelete
            ? _DeleteConfirmRow(
                message: copy.deleteConfirm(lineup.name),
                cancelLabel: copy.cancelDelete,
                confirmLabel: copy.confirmDelete,
                onCancel: onCancelDelete,
                onConfirm: onConfirmDelete,
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: ExcludeSemantics(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _MiniCourtPreview(slots: lineup.slots),
                          const SizedBox(width: ViroSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  lineup.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.titleSmall?.copyWith(
                                    color: palette.brandText,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: ViroSpacing.xs),
                                ViroAvatarStack(items: avatars),
                                if (warnings.unavailable > 0 ||
                                    warnings.unconfirmed > 0) ...[
                                  const SizedBox(height: ViroSpacing.xs),
                                  Wrap(
                                    spacing: ViroSpacing.xs,
                                    runSpacing: ViroSpacing.xs,
                                    children: [
                                      if (warnings.unavailable > 0)
                                        ViroStatusBadge(
                                          label: copy.unavailableBadge(
                                            warnings.unavailable,
                                          ),
                                          tone: ViroStatusTone.danger,
                                          compact: true,
                                        ),
                                      if (warnings.unconfirmed > 0)
                                        ViroStatusBadge(
                                          label: copy.unconfirmedBadge(
                                            warnings.unconfirmed,
                                          ),
                                          tone: ViroStatusTone.warning,
                                          compact: true,
                                        ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  ViroPressable(
                    onTap: onDelete,
                    label: copy.deleteTooltip,
                    floating: false,
                    child: SizedBox.square(
                      dimension: ViroSpacing.minTouchTarget,
                      child: Center(
                        child: ViroIcon(
                          ViroIcons.trash,
                          color: palette.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Bandeau de confirmation Annuler / Supprimer.
class _DeleteConfirmRow extends StatelessWidget {
  const _DeleteConfirmRow({
    required this.message,
    required this.cancelLabel,
    required this.confirmLabel,
    required this.onCancel,
    required this.onConfirm,
  });

  final String message;
  final String cancelLabel;
  final String confirmLabel;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          message,
          style: theme.bodyMedium?.copyWith(color: palette.textPrimary),
        ),
        const SizedBox(height: ViroSpacing.sm),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: onCancel,
                child: Text(cancelLabel),
              ),
            ),
            const SizedBox(width: ViroSpacing.sm),
            Expanded(
              child: ElevatedButton(
                onPressed: onConfirm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: ViroColors.error,
                ),
                child: Text(confirmLabel),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Mini-schéma 2×3 des zones occupées (ordre d’affichage 4-3-2 / 5-6-1).
class _MiniCourtPreview extends StatelessWidget {
  const _MiniCourtPreview({required this.slots});

  final LineupSlots slots;

  static const _zoneOrder = [4, 3, 2, 5, 6, 1];

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    const size = 36.0;
    const gap = 3.0;
    const dot = 8.0;

    return SizedBox(
      width: size,
      height: size,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var row = 0; row < 2; row++) ...[
            if (row > 0) const SizedBox(height: gap),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var col = 0; col < 3; col++) ...[
                  if (col > 0) const SizedBox(width: gap),
                  _CourtDot(
                    size: dot,
                    filled: slots.zones.containsKey(_zoneOrder[row * 3 + col]),
                    color: palette.accent,
                    emptyColor: palette.textMuted,
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Point d’une case du mini-terrain.
class _CourtDot extends StatelessWidget {
  const _CourtDot({
    required this.size,
    required this.filled,
    required this.color,
    required this.emptyColor,
  });

  final double size;
  final bool filled;
  final Color color;
  final Color emptyColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: filled ? color : emptyColor.withValues(alpha: 0.25),
        border: filled
            ? null
            : Border.all(color: emptyColor.withValues(alpha: 0.45)),
      ),
    );
  }
}
