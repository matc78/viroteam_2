import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_colors.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/models/match_lineup.dart';
import 'package:viro_team_v2/services/lineup/lineup_formations.dart';
import 'package:viro_team_v2/widgets/common/viro_avatar_stack.dart';
import 'package:viro_team_v2/widgets/common/viro_card.dart';
import 'package:viro_team_v2/widgets/common/viro_pressable.dart';
import 'package:viro_team_v2/widgets/common/viro_status_badge.dart';
import 'package:viro_team_v2/widgets/common/whiteboard/whiteboard_painter.dart';

/// Tuile d’une compo enregistrée : mini-terrain avec les initiales à leur
/// place, nom, alertes, corbeille (ou confirmation inline).
class MatchLineupListTile extends StatelessWidget {
  const MatchLineupListTile({
    super.key,
    required this.lineup,
    required this.zoneAvatars,
    required this.liberoAvatar,
    required this.warnings,
    required this.onLoad,
    required this.onDelete,
    required this.confirmingDelete,
    required this.onCancelDelete,
    required this.onConfirmDelete,
    this.formation,
  });

  /// Compo affichée (nom + emplacements).
  final SavedLineup lineup;

  /// Pastille par zone occupée (1 à 6), déjà résolue face au match.
  final Map<int, ViroAvatarStackItem> zoneAvatars;

  /// Pastille du libéro, `null` si la case est vide.
  final ViroAvatarStackItem? liberoAvatar;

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

  /// Formation de la compo (foot, rugby…) : mini-terrain à postes au lieu du
  /// mini-terrain de volley ; `null` au volley.
  final LineupFormation? formation;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final copy = AppCopy.lineup;
    // Libellé porté par la carte seule (pas le mini-terrain ni les badges).
    final cardLabel = copy.avatarsSemantics(
      name: lineup.name,
      unavailable: warnings.unavailable,
      unconfirmed: warnings.unconfirmed,
    );
    final hasWarnings = warnings.unavailable > 0 || warnings.unconfirmed > 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: ViroSpacing.sm),
      child: ViroCard(
        onTap: confirmingDelete ? null : onLoad,
        padding: const EdgeInsets.all(ViroSpacing.sm),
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
                children: [
                  Expanded(
                    child: ExcludeSemantics(
                      child: Row(
                        children: [
                          if (formation case final shape?)
                            _MiniLineupPitch(
                              formation: shape,
                              zoneAvatars: zoneAvatars,
                            )
                          else
                            _MiniLineupCourt(
                              zoneAvatars: zoneAvatars,
                              liberoAvatar: liberoAvatar,
                            ),
                          const SizedBox(width: ViroSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  lineup.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.titleSmall?.copyWith(
                                    color: palette.brandText,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  copy.filledBadge(
                                    filled: lineup.slots.filledCount,
                                    hasLibero: lineup.slots.liberoId != null,
                                    total: formation?.slotCount ?? 6,
                                  ),
                                  style: theme.bodySmall?.copyWith(
                                    color: palette.textSecondary,
                                  ),
                                ),
                                if (hasWarnings) ...[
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

/// Mini demi-terrain : filet en haut, zones 4-3-2 / 5-6-1 avec les
/// initiales à leur place, libéro à droite de la ligne arrière.
class _MiniLineupCourt extends StatelessWidget {
  const _MiniLineupCourt({
    required this.zoneAvatars,
    required this.liberoAvatar,
  });

  final Map<int, ViroAvatarStackItem> zoneAvatars;
  final ViroAvatarStackItem? liberoAvatar;

  /// Ordre d’affichage des zones (avant : 4-3-2, arrière : 5-6-1).
  static const _zoneOrder = [4, 3, 2, 5, 6, 1];

  static const double _dot = 28;
  static const double _gap = 4;
  static const double _pad = 6;
  static const double _netHeight = 3;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final colors = WhiteboardColors.of(palette);

    Widget row(int start) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var col = 0; col < 3; col++) ...[
          if (col > 0) const SizedBox(width: _gap),
          _slot(_zoneOrder[start + col], colors),
        ],
      ],
    );

    final court = Container(
      decoration: BoxDecoration(
        color: colors.court,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.lines.withValues(alpha: 0.35)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Filet : barre pleine largeur (étirée par IntrinsicWidth).
          Container(height: _netHeight, color: colors.net),
          Padding(
            padding: const EdgeInsets.fromLTRB(_pad, _pad, _pad, _pad),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                row(0),
                const SizedBox(height: _gap),
                row(3),
              ],
            ),
          ),
        ],
      ),
    );

    final libero = liberoAvatar;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        IntrinsicWidth(child: court),
        const SizedBox(width: _gap),
        Padding(
          padding: const EdgeInsets.only(bottom: _pad),
          child: libero == null
              ? _EmptySlot(size: _dot, color: ViroColors.warning)
              : ViroAvatarDot(item: libero, size: _dot),
        ),
      ],
    );
  }

  Widget _slot(int zone, WhiteboardColors colors) {
    final item = zoneAvatars[zone];
    if (item == null) return _EmptySlot(size: _dot, color: colors.lines);
    return ViroAvatarDot(item: item, size: _dot);
  }
}

/// Mini-terrain d'un sport à formation : une pastille par poste, à sa place
/// (but adverse en haut).
class _MiniLineupPitch extends StatelessWidget {
  const _MiniLineupPitch({required this.formation, required this.zoneAvatars});

  final LineupFormation formation;
  final Map<int, ViroAvatarStackItem> zoneAvatars;

  static const double _width = 64;
  static const double _height = 84;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final colors = WhiteboardColors.of(palette);
    final dot = formation.slotCount > 11 ? 13.0 : 16.0;
    return Container(
      width: _width,
      height: _height,
      decoration: BoxDecoration(
        color:
            (formation.sport == LineupSport.football ||
                        formation.sport == LineupSport.rugby
                    ? ViroColors.sportGreen
                    : ViroColors.sportOrange)
                .withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.lines.withValues(alpha: 0.35)),
      ),
      child: Stack(
        children: [
          for (final position in formation.positions)
            Positioned(
              left: (position.x * _width - dot / 2).clamp(0, _width - dot),
              top: (position.y * _height - dot / 2).clamp(0, _height - dot),
              child: zoneAvatars[position.slot] == null
                  ? _EmptySlot(size: dot, color: colors.lines)
                  : ViroAvatarDot(item: zoneAvatars[position.slot]!, size: dot),
            ),
        ],
      ),
    );
  }
}

/// Case vide du mini-terrain : petit cercle discret.
class _EmptySlot extends StatelessWidget {
  const _EmptySlot({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: Center(
        child: Container(
          width: size * 0.5,
          height: size * 0.5,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: color.withValues(alpha: 0.5), width: 1.5),
          ),
        ),
      ),
    );
  }
}
