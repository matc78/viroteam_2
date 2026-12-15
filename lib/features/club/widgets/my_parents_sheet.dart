import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/features/members/widgets/my_parent_section.dart';
import 'package:viro_team_v2/models/club.dart';
import 'package:viro_team_v2/models/club_member.dart';

/// Feuille « Mon parent » ouverte depuis le menu du club : reprend la carte
/// [MyParentSection] (inviter ou gérer le parent de sa fiche).
class MyParentsSheet extends StatelessWidget {
  const MyParentsSheet({
    super.key,
    required this.club,
    required this.member,
    this.accentColor,
  });

  final Club club;
  final ClubMember member;
  final Color? accentColor;

  /// Ouvre la feuille pour la fiche [member] du club [club].
  static Future<void> show(
    BuildContext context, {
    required Club club,
    required ClubMember member,
    Color? accentColor,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => MyParentsSheet(
        club: club,
        member: member,
        accentColor: accentColor,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        ViroSpacing.screenHorizontal,
        0,
        ViroSpacing.screenHorizontal,
        ViroSpacing.lg,
      ),
      child: MyParentSection(
        club: club,
        member: member,
        accentColor: accentColor,
      ),
    );
  }
}
