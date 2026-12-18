import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_club_showcase.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/utils/locker_view.dart';

/// Rond d'une tête d'affiche partagée par plusieurs ex aequo : mini-avatars
/// groupés (deux côte à côte, trois en triangle), cerclés de la surface pour
/// se détacher les uns des autres. Au-delà de
/// [ViroClubShowcase.headlinerTieMax], la dernière pastille affiche « +n ».
///
/// [avatarOf] dessine l'avatar d'un détenteur à la taille donnée (personne
/// ou équipe). Décoratif : la légende « n joueurs » est portée à côté.
class LockerHeadlinerTieAvatar extends StatelessWidget {
  const LockerHeadlinerTieAvatar({
    super.key,
    required this.holders,
    required this.size,
    required this.avatarOf,
  });

  final List<LockerRow> holders;
  final double size;
  final Widget Function(LockerRow row, double size) avatarOf;

  @override
  Widget build(BuildContext context) {
    const mini = ViroClubShowcase.headlinerTieAvatar;
    const outline = ViroClubShowcase.headlinerTieOutline;
    const inset = ViroClubShowcase.headlinerTieInset;
    const max = ViroClubShowcase.headlinerTieMax;
    final overflow = holders.length > max;
    final shown = holders.take(overflow ? max - 1 : max).toList();
    final slots = shown.length + (overflow ? 1 : 0);

    // Deux : côte à côte au milieu ; trois : deux en haut, un en bas.
    final positions = slots <= 2
        ? [
            Offset(inset, (size - mini) / 2),
            Offset(size - mini - inset, (size - mini) / 2),
          ]
        : [
            const Offset(inset, inset),
            Offset(size - mini - inset, inset),
            Offset((size - mini) / 2, size - mini),
          ];

    final palette = context.viroPalette;
    Widget outlined(Widget child) => Container(
      padding: const EdgeInsets.all(outline),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: palette.surfaceCard,
      ),
      child: child,
    );

    final pastilles = [
      for (final row in shown) outlined(avatarOf(row, mini - outline * 2)),
      if (overflow)
        outlined(
          _MoreBubble(
            count: holders.length - shown.length,
            size: mini - outline * 2,
          ),
        ),
    ];

    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          children: [
            for (final (index, pastille) in pastilles.indexed)
              Positioned(
                left: positions[index].dx,
                top: positions[index].dy,
                child: pastille,
              ),
          ],
        ),
      ),
    );
  }
}

/// Pastille « +n » : ex aequo qui ne tiennent pas dans le rond.
class _MoreBubble extends StatelessWidget {
  const _MoreBubble({required this.count, required this.size});

  final int count;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: palette.surfaceMuted,
      ),
      child: Text(
        AppCopy.clubLocker.headlinerTieMore(count),
        style: TextStyle(
          color: palette.textSecondary,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.36,
        ),
      ),
    );
  }
}
