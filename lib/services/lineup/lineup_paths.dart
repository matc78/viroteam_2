import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:viro_team_v2/config/project_config.dart';

/// Chemins Firestore des compos de volley : bibliothèque de l'équipe et
/// compo d'un match.
class LineupPaths {
  /// Crée les chemins sur [db] (toujours `appFirestore` hors tests).
  const LineupPaths(this.db);

  final FirebaseFirestore db;

  /// Collection `clubs/{clubId}/teams/{teamId}/lineups` (compos enregistrées).
  CollectionReference<Map<String, dynamic>> saved(
    String clubId,
    String teamId,
  ) => db
      .collection(ProjectConfig.clubsCollection)
      .doc(clubId)
      .collection(ProjectConfig.teamsSubcollection)
      .doc(teamId)
      .collection(ProjectConfig.lineupsSubcollection);

  /// Collection
  /// `clubs/{clubId}/events/{eventId}/matchLineups/{teamId}/coachProposals`
  /// (une proposition par coach, id = uid du coach).
  CollectionReference<Map<String, dynamic>> proposals(
    String clubId,
    String eventId,
    String teamId,
  ) => db
      .collection(ProjectConfig.clubsCollection)
      .doc(clubId)
      .collection(ProjectConfig.eventsSubcollection)
      .doc(eventId)
      .collection(ProjectConfig.matchLineupsSubcollection)
      .doc(teamId)
      .collection(ProjectConfig.coachProposalsSubcollection);
}
