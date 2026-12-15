import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:viro_team_v2/config/project_config.dart';
import 'package:viro_team_v2/constants/firestore_fields.dart';
import 'package:viro_team_v2/models/locker_stats.dart';
import 'package:viro_team_v2/utils/firestore_instance.dart';

/// Lecture des stats de vestiaire (écrites par les Functions) et réglage des
/// trophées piquants d'une équipe.
class LockerStatsService {
  LockerStatsService({FirebaseFirestore? firestore})
    : _db = firestore ?? appFirestore;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _club(String clubId) =>
      _db.collection(ProjectConfig.clubsCollection).doc(clubId);

  CollectionReference<Map<String, dynamic>> _stats(String clubId) =>
      _club(clubId).collection(ProjectConfig.lockerStatsSubcollection);

  /// Stats publiques de l'équipe [teamId] ; `null` tant qu'elles ne sont pas calculées.
  Stream<TeamLockerStats?> watchTeam({
    required String clubId,
    required String teamId,
  }) => _stats(clubId)
      .doc(teamId)
      .snapshots()
      .map((snap) => TeamLockerStats.fromMap(snap.data()));

  /// Trophées de composition de l'équipe (coachs et admins seulement).
  Stream<TeamLockerStaffStats?> watchTeamStaff({
    required String clubId,
    required String teamId,
  }) => _stats(clubId)
      .doc(teamId)
      .collection(ProjectConfig.lockerStaffSubcollection)
      .doc(ProjectConfig.lockerStaffLineupsDocId)
      .snapshots()
      .map((snap) => TeamLockerStaffStats.fromMap(snap.data()));

  /// Trophées du club (réservé à qui voit tout le club).
  Stream<ClubLockerStats?> watchClub({required String clubId}) => _stats(clubId)
      .doc(ProjectConfig.lockerClubDocId)
      .snapshots()
      .map((snap) => ClubLockerStats.fromMap(snap.data()));

  /// Active ou coupe les trophées piquants (absences) de l'équipe [teamId].
  Future<void> setSpicyTrophies({
    required String clubId,
    required String teamId,
    required bool enabled,
  }) => _club(clubId)
      .collection(ProjectConfig.teamsSubcollection)
      .doc(teamId)
      .update({FirestoreFields.lockerSpicyTrophies: enabled});
}
