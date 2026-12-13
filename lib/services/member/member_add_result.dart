import 'package:viro_team_v2/models/club_invitation.dart';
import 'package:viro_team_v2/models/club_member.dart';

/// Résultat de la création d'une fiche membre pré-remplie avec son
/// invitation `pending` ([MemberService.addMemberWithInvitation]).
class AddMemberResult {
  const AddMemberResult({
    required this.member,
    required this.invitation,
  });

  final ClubMember member;
  final ClubInvitation invitation;
}
