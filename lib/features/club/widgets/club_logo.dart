import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/features/club/providers/club_detail_providers.dart';
import 'package:viro_team_v2/features/club/utils/name_initials.dart';
import 'package:viro_team_v2/features/club/widgets/club_context_avatar.dart';
import 'package:viro_team_v2/models/club.dart';
import 'package:viro_team_v2/utils/club_color.dart';

/// Logo rond du club : sa photo, sinon ses initiales sur la couleur du club.
/// Décoratif : le nom du club est toujours écrit à côté.
class ClubLogo extends ConsumerWidget {
  const ClubLogo({super.key, required this.club, required this.size});

  final Club club;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accent = ref.watch(clubMemberAccentProvider(club.id));
    final logoUrl = club.logoUrl?.trim();
    if (logoUrl != null && logoUrl.isNotEmpty) {
      return ExcludeSemantics(
        child: ClubContextAvatar(
          club: club,
          accentColor: accent,
          size: size,
          borderRadius: size / 2,
        ),
      );
    }
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(shape: BoxShape.circle, color: accent),
        child: Text(
          nameInitials(club.name, maxLetters: 3),
          style: TextStyle(
            color: inkOnBrandColor(accent),
            fontWeight: FontWeight.w800,
            fontSize: size * 0.31,
          ),
        ),
      ),
    );
  }
}
