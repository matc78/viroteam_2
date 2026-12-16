import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/widgets/common/viro_card.dart';

/// Contenant d'une section de la fiche club (en-tête, matchs à domicile,
/// vestiaire) : carte de surface dans la marge de page, sans padding
/// horizontal. Le contenu garde sa propre marge intérieure, et ce qui défile
/// (carrousel, périmètres) va de bord à bord de la carte, qui le rogne.
class ClubSectionCard extends StatelessWidget {
  const ClubSectionCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ViroCard(
    margin: const EdgeInsets.symmetric(
      horizontal: ViroSpacing.screenHorizontal,
    ),
    padding: const EdgeInsets.symmetric(vertical: ViroSpacing.md),
    child: child,
  );
}
