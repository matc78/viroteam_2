import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:viro_team_v2/config/project_config.dart';
import 'package:viro_team_v2/constants/firestore_fields.dart';
import 'package:viro_team_v2/models/locker_clicker.dart';
import 'package:viro_team_v2/utils/cloud_callable.dart';
import 'package:viro_team_v2/utils/firestore_instance.dart';

/// Clé du motif de refus dans `FirebaseFunctionsException.details`.
const String _refusalReasonKey = 'reason';

/// Clicker « Le doigt d'or » : records d'équipe et état perso (lus en direct,
/// écrits par les Functions), lancement et soumission d'une partie.
class LockerClickerService {
  LockerClickerService({
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
  }) : _db = firestore ?? appFirestore,
       _functions =
           functions ?? FirebaseFunctions.instanceFor(region: 'europe-west1');

  final FirebaseFirestore _db;
  final FirebaseFunctions _functions;

  DocumentReference<Map<String, dynamic>> _club(String clubId) =>
      _db.collection(ProjectConfig.clubsCollection).doc(clubId);

  /// Records de saison de l'équipe [teamId] ; `null` tant qu'aucun record.
  Stream<LockerClickerRecords?> watchRecords({
    required String clubId,
    required String teamId,
  }) => _club(clubId)
      .collection(ProjectConfig.lockerStatsSubcollection)
      .doc(teamId)
      .collection(ProjectConfig.lockerClickerSubcollection)
      .doc(ProjectConfig.lockerClickerDocId)
      .snapshots()
      .map((snap) => LockerClickerRecords.fromMap(snap.data()));

  /// Partie de la semaine et record perso de la fiche [memberId] (= uid du
  /// compte connecté : lisible par son propriétaire seulement) ; `null` si
  /// jamais joué.
  Stream<LockerClickerState?> watchMyState({
    required String clubId,
    required String memberId,
  }) => _club(clubId)
      .collection(ProjectConfig.lockerClickerStateSubcollection)
      .doc(memberId)
      .snapshots()
      .map((snap) => LockerClickerState.fromMap(snap.data()));

  /// Lance (et consomme) la partie de la semaine dans [clubId] ; retourne
  /// le `gameId` à renvoyer à [submit]. Lève [LockerClickerRefusedException]
  /// (`notAPlayer`, `alreadyPlayed`) sur refus métier.
  Future<String> start(String clubId) async {
    final data = await _call('startLockerClicker', {
      FirestoreFields.clubId: clubId,
    });
    final gameId = data[FirestoreFields.clickerGameId];
    if (gameId is! String || gameId.isEmpty) {
      throw StateError('startLockerClicker : gameId manquant');
    }
    return gameId;
  }

  /// Soumet le score [taps] de la partie [gameId] jouée en [durationMs] ;
  /// le rang renvoyé est celui de l'équipe [teamId] (feuille ouverte) si le
  /// compte y joue, sinon de sa première équipe.
  /// Lève [LockerClickerRefusedException] (`unknownGame`,
  /// `alreadySubmitted`, `notAPlayer`) sur refus métier ; un score hors
  /// bornes revient avec `accepted: false`.
  Future<LockerClickerSubmitResult> submit({
    required String clubId,
    required String gameId,
    required int taps,
    required int durationMs,
    String? teamId,
  }) async {
    final data = await _call('submitLockerClicker', {
      FirestoreFields.clubId: clubId,
      FirestoreFields.clickerGameId: gameId,
      FirestoreFields.clickerTaps: taps,
      FirestoreFields.clickerDurationMs: durationMs,
      FirestoreFields.teamId: ?teamId,
    });
    return LockerClickerSubmitResult.fromMap(data);
  }

  Future<Map<String, dynamic>> _call(
    String name,
    Map<String, Object> payload,
  ) async {
    try {
      final result = await _functions
          .httpsCallable(cloudCallableName(name))
          .call<Object?>(payload);
      final data = result.data;
      return data is Map ? Map<String, dynamic>.from(data) : const {};
    } on FirebaseFunctionsException catch (error) {
      final details = error.details;
      final refusal = details is Map
          ? LockerClickerRefusal.fromCode(details[_refusalReasonKey])
          : null;
      if (refusal != null) throw LockerClickerRefusedException(refusal);
      rethrow;
    }
  }
}
