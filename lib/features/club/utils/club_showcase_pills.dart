import 'package:viro_team_v2/features/club/widgets/club_showcase_header.dart';
import 'package:viro_team_v2/models/club_member.dart';
import 'package:viro_team_v2/models/club_permission.dart';
import 'package:viro_team_v2/models/club_team.dart';
import 'package:viro_team_v2/widgets/common/viro_role_badge.dart';

/// Pastilles de l'en-tête de la fiche club, à partir des badges dérivés de
/// la fiche ([ClubMember.badges]) : Admin, puis Coach (une par équipe
/// entraînée), Joueur (une par équipe jouée), « Membre » si la fiche n'a
/// aucun de ces badges, enfin « Parent » si [isParent]. Sans fiche ([member]
/// `null`) : « Parent » seul s'il y a lieu.
///
/// [teams] (équipes du club, dans leur ordre d'affichage) donne l'ordre et
/// les noms ; une équipe pas encore chargée n'a pas de pastille.
List<ClubShowcaseRolePill> buildClubShowcasePills({
  required ClubMember? member,
  required List<ClubTeam> teams,
  required bool isParent,
}) {
  final coached = member?.coachTeamIds.toSet() ?? const <String>{};
  final played = {...?member?.teamIds}.difference(coached);
  final badges = member?.badges ?? const <MemberBadge>[];
  return [
    if (badges.contains(MemberBadge.admin))
      const ClubShowcaseRolePill(role: ViroRole.admin),
    for (final team in teams)
      if (coached.contains(team.id))
        ClubShowcaseRolePill(role: ViroRole.coach, teamName: team.name),
    for (final team in teams)
      if (played.contains(team.id))
        ClubShowcaseRolePill(role: ViroRole.player, teamName: team.name),
    if (badges.contains(MemberBadge.member))
      const ClubShowcaseRolePill(role: ViroRole.member),
    if (isParent) const ClubShowcaseRolePill(role: ViroRole.parent),
  ];
}
