import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/services/lineup/lineup_formations.dart';
import 'package:viro_team_v2/widgets/common/viro_selectable_row.dart';

/// Feuille de choix de la formation (foot, rugby…).
class LineupFormationSheet extends StatelessWidget {
  const LineupFormationSheet({
    super.key,
    required this.formations,
    required this.selectedId,
  });

  /// Formations proposées pour le sport.
  final List<LineupFormation> formations;

  /// Formation actuelle.
  final String selectedId;

  /// Part maximale de la hauteur d'écran occupée par la feuille.
  static const double maxHeightFactor = 0.75;

  /// Ouvre la feuille ; retourne la formation choisie (ou `null`).
  static Future<LineupFormation?> show({
    required BuildContext context,
    required List<LineupFormation> formations,
    required String selectedId,
  }) {
    return showModalBottomSheet<LineupFormation>(
      context: context,
      isScrollControlled: true,
      // Longue liste (foot) : la feuille défile au lieu de couvrir l'écran.
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * maxHeightFactor,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) =>
          LineupFormationSheet(formations: formations, selectedId: selectedId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final textTheme = Theme.of(context).textTheme;
    final copy = AppCopy.lineup;
    final standardStarters = formations.isEmpty
        ? null
        : lineupStandardStarters(formations.first.sport);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          ViroSpacing.md,
          ViroSpacing.md,
          ViroSpacing.md,
          ViroSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: ViroSpacing.sm),
              child: Text(
                copy.formationSheetTitle,
                style: textTheme.titleLarge?.copyWith(
                  color: palette.brandText,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: ViroSpacing.sm),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: formations.length,
                itemBuilder: (context, index) {
                  final formation = formations[index];
                  return ViroSelectableRow(
                    selected: formation.id == selectedId,
                    title: copy.formationLabel(formation.id),
                    // Effectif rappelé seulement s'il sort de l'habituel
                    // (foot à 8, rugby à 7…).
                    subtitle: formation.slotCount == standardStarters
                        ? null
                        : Text(
                            copy.formationStarters(formation.slotCount),
                            style: textTheme.bodySmall?.copyWith(
                              color: palette.textSecondary,
                            ),
                          ),
                    onChanged: (_) => Navigator.of(context).pop(formation),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
