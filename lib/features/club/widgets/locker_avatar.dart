import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/features/club/utils/name_initials.dart';

/// Avatar d'une ligne du vestiaire : photo, sinon initiales sur l'accent
/// adouci ; ma ligne (ou celle de l'enfant suivi) en accent plein.
///
/// [ringColor] entoure l'avatar d'un liseré de surface puis d'un anneau
/// (médaille du podium). Décoratif : le libellé est porté par la ligne.
class LockerAvatar extends StatelessWidget {
  const LockerAvatar({
    super.key,
    required this.name,
    required this.size,
    this.photoUrl,
    this.isMe = false,
    this.ringColor,
    this.ringWidth = 0,
  });

  final String name;
  final double size;
  final String? photoUrl;
  final bool isMe;
  final Color? ringColor;
  final double ringWidth;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final photo = photoUrl?.trim();
    final initials = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isMe
            ? palette.accentFill
            : Color.lerp(
                palette.surfaceCard,
                palette.accent,
                palette.isDark ? 0.3 : 0.16,
              ),
      ),
      child: Text(
        nameInitials(name),
        style: TextStyle(
          color: isMe
              ? palette.onAccent
              : palette.readableAccent(palette.accent),
          fontWeight: FontWeight.w800,
          fontSize: size * 0.32,
        ),
      ),
    );

    final Widget avatar = photo == null || photo.isEmpty
        ? initials
        : ClipOval(
            child: Image.network(
              photo,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => initials,
            ),
          );

    final ring = ringColor;
    if (ring == null || ringWidth <= 0) return ExcludeSemantics(child: avatar);
    return ExcludeSemantics(
      child: Container(
        padding: EdgeInsets.all(ringWidth),
        decoration: BoxDecoration(shape: BoxShape.circle, color: ring),
        child: Container(
          padding: EdgeInsets.all(ringWidth),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: palette.surfaceCard,
          ),
          child: avatar,
        ),
      ),
    );
  }
}
