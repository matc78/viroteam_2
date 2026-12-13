import 'package:flutter/material.dart';

import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';

/// Titre de section de la fiche club : pastille verticale d'accent (ou retrait
/// simple sans accent), texte en semi-gras.
class ClubDetailSectionTitle extends StatelessWidget {
  const ClubDetailSectionTitle({super.key, required this.title, this.accentColor});

  final String title;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final titleStyle = Theme.of(context).textTheme.titleMedium?.copyWith(
      color: palette.brandText,
      fontWeight: FontWeight.w700,
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(
        accentColor != null ? 0 : ViroSpacing.screenHorizontal,
        ViroSpacing.lg,
        ViroSpacing.screenHorizontal,
        ViroSpacing.sm,
      ),
      child: Row(
        children: [
          if (accentColor != null) ...[
            Container(
              width: 3,
              height: 20,
              margin: const EdgeInsets.only(
                left: ViroSpacing.screenHorizontal,
                right: ViroSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: accentColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
          Expanded(child: Text(title, style: titleStyle)),
        ],
      ),
    );
  }
}
