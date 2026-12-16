import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:viro_team_v2/config/project_config.dart';
import 'package:viro_team_v2/constants/firestore_fields.dart';
import 'package:viro_team_v2/utils/cloud_callable.dart';
import 'package:viro_team_v2/utils/firestore_instance.dart';

/// Consentement aux stats d'usage du vestiaire (`users/{uid}.usageStatsOptIn`).
/// Le client ne l'écrit jamais lui-même (règles) : il passe par la callable
/// `setUsageStatsOptIn`, qui supprime aussi les compteurs au retrait.
class UsageOptInService {
  UsageOptInService({
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
  }) : _db = firestore ?? appFirestore,
       _functions =
           functions ?? FirebaseFunctions.instanceFor(region: 'europe-west1');

  final FirebaseFirestore _db;
  final FirebaseFunctions _functions;

  /// `true` si le compte [uid] a accepté d'être mesuré (absent = non).
  Stream<bool> watchOptIn(String uid) => _db
      .collection(ProjectConfig.usersCollection)
      .doc(uid)
      .snapshots()
      .map((snap) => snap.data()?[FirestoreFields.usageStatsOptIn] == true)
      .distinct();

  /// Active ou retire le consentement du compte connecté. Retrait : la
  /// callable passe le drapeau à faux puis supprime tous ses `usageDays`.
  Future<void> setOptIn(bool enabled) async {
    await _functions
        .httpsCallable(cloudCallableName('setUsageStatsOptIn'))
        .call<Object?>({FirestoreFields.usageOptInEnabled: enabled});
  }
}
