import 'package:viro_team_v2/models/club_access.dart';
import 'package:viro_team_v2/models/club_team.dart';

/// Nature d'un périmètre du vestiaire.
enum LockerScopeKind { playedTeam, coachedTeam, club }

/// Une puce du vestiaire : une équipe ou le club entier.
class LockerScope {
  const LockerScope({
    required this.id,
    required this.kind,
    required this.teamName,
    required this.showsCard,
    required this.showsLineupTrophies,
    this.teamId,
  });

  /// Identifiant de puce : id d'équipe, ou `_club`.
  final String id;
  final LockerScopeKind kind;

  /// `null` pour le périmètre club.
  final String? teamId;
  final String teamName;

  /// Affiche la carte personnelle du joueur (équipe jouée).
  final bool showsCard;

  /// Affiche les trophées de composition (titulaires / banc).
  final bool showsLineupTrophies;
}

/// Périmètres du vestiaire pour [memberId] (la fiche cible : soi ou l'enfant).
///
/// Ordre : équipes jouées, équipes coachées, club ; au sein d'un groupe,
/// l'ordre de [teams]. Une équipe à la fois jouée et coachée donne une seule
/// puce `coachedTeam` avec carte. En [childView], seulement les équipes jouées
/// de l'enfant : ni coach, ni club, ni trophées de composition.
List<LockerScope> buildLockerScopes({
  required List<ClubTeam> teams,
  required String? memberId,
  required ClubAccess access,
  required bool childView,
}) {
  final played = <ClubTeam>{
    if (memberId != null)
      for (final team in teams)
        if (team.playerIds.contains(memberId)) team,
  };

  if (childView) {
    return [
      for (final team in teams)
        if (played.contains(team))
          LockerScope(
            id: team.id,
            kind: LockerScopeKind.playedTeam,
            teamId: team.id,
            teamName: team.name,
            showsCard: true,
            showsLineupTrophies: false,
          ),
    ];
  }

  final coached = {
    for (final team in teams)
      if (access.coachesTeam(team.id)) team,
  };
  return [
    for (final team in teams)
      if (played.contains(team) && !coached.contains(team))
        LockerScope(
          id: team.id,
          kind: LockerScopeKind.playedTeam,
          teamId: team.id,
          teamName: team.name,
          showsCard: true,
          showsLineupTrophies: access.isAdmin,
        ),
    for (final team in teams)
      if (coached.contains(team))
        LockerScope(
          id: team.id,
          kind: LockerScopeKind.coachedTeam,
          teamId: team.id,
          teamName: team.name,
          showsCard: played.contains(team),
          showsLineupTrophies: true,
        ),
    if (access.seesWholeClub)
      LockerScope(
        id: lockerClubScopeId,
        kind: LockerScopeKind.club,
        teamName: '',
        showsCard: false,
        showsLineupTrophies: access.isAdmin,
      ),
  ];
}

/// Identifiant de la puce « club ».
const String lockerClubScopeId = '_club';
