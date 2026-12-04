import 'package:flutter/material.dart';

/// Point de couleur d'une catégorie d'équipe (`TeamCategoryTone`), devant le
/// nom d'une équipe ou d'un groupe : même taille partout.
class ViroTeamCategoryDot extends StatelessWidget {
  const ViroTeamCategoryDot({super.key, required this.color});

  /// Couleur de la catégorie.
  final Color color;

  /// Diamètre du point.
  static const double size = 10;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
