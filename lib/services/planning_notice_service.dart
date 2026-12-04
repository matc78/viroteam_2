import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:viro_team_v2/config/project_config.dart';
import 'package:viro_team_v2/constants/firestore_fields.dart';
import 'package:viro_team_v2/models/planning_notice.dart';
import 'package:viro_team_v2/utils/cloud_callable.dart';
import 'package:viro_team_v2/utils/firestore_instance.dart';

/// Lecture et actions sur les notices planning (FFVB).
class PlanningNoticeService {
  /// Crée le service notices planning.
  PlanningNoticeService({
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
  })  : _db = firestore ?? appFirestore,
        _functions = functions ??
            FirebaseFunctions.instanceFor(region: 'europe-west1');

  final FirebaseFirestore _db;
  final FirebaseFunctions _functions;

  CollectionReference<Map<String, dynamic>> _notices(String clubId) => _db
      .collection(ProjectConfig.clubsCollection)
      .doc(clubId)
      .collection(ProjectConfig.planningNoticesSubcollection);

  /// Notices que [memberId] n’a pas encore traitées, les plus récentes
  /// d’abord. Requête sur `pendingMemberIds` (vidé à l’acquittement et à la
  /// clôture) : les notices traitées ne comptent jamais dans la limite.
  Stream<List<PlanningNotice>> watchForMember({
    required String clubId,
    required String memberId,
  }) {
    return _notices(clubId)
        .where(FirestoreFields.pendingMemberIds, arrayContains: memberId)
        .limit(40)
        .snapshots()
        .map((snap) {
          final notices = snap.docs
              .map(PlanningNotice.fromDoc)
              .where((notice) => notice.isPendingFor(memberId))
              .toList();
          notices.sort((a, b) {
            final aAt = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            final bAt = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            return bAt.compareTo(aAt);
          });
          return notices;
        });
  }

  /// Acquitte une notice (`acknowledgePlanningNotice`).
  Future<void> acknowledge({
    required String clubId,
    required String noticeId,
  }) async {
    await _functions
        .httpsCallable(cloudCallableName('acknowledgePlanningNotice'))
        .call(<String, dynamic>{
      'clubId': clubId,
      'noticeId': noticeId,
    });
  }

  /// Rétablit un match FFVB annulé (`restoreFederationEvent`).
  Future<void> restore({
    required String clubId,
    required String eventId,
    String? noticeId,
  }) async {
    await _functions
        .httpsCallable(cloudCallableName('restoreFederationEvent'))
        .call(<String, dynamic>{
      'clubId': clubId,
      'eventId': eventId,
      if (noticeId != null && noticeId.isNotEmpty) 'noticeId': noticeId,
    });
  }
}
