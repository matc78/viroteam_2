import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/features/club/widgets/club_context_avatar.dart';
import 'package:viro_team_v2/models/club.dart';
import 'package:viro_team_v2/utils/club_color.dart';

/// Logo rond du club, identique à celui de la pastille de l'accueil
/// (`ClubSelectorBarAvatar`) : sa photo, sinon l'emoji de son sport, cerclé
/// de la couleur du club. Décoratif : le nom du club est toujours écrit à
/// côté.
class ClubLogo extends StatelessWidget {
  const ClubLogo({super.key, required this.club, required this.size});

  final Club club;
  final double size;

  @override
  Widget build(BuildContext context) {
    final accent = clubAccentColor(
      brandColorHex: club.brandColorHex,
      clubId: club.id,
    );
    return ExcludeSemantics(
      child: ClubContextAvatar(
        club: club,
        accentColor: context.viroPalette.readableAccent(accent),
        size: size,
        borderRadius: size / 2,
      ),
    );
  }
}
