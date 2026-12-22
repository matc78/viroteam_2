import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:viro_team_v2/config/project_config.dart';
import 'package:viro_team_v2/constants/firestore_fields.dart';
import 'package:viro_team_v2/models/club_guide_progress.dart';
import 'package:viro_team_v2/utils/firestore_instance.dart';

/// Écriture de l'avancement du guide de lancement dans `users/{uid}`
/// (la lecture passe par `clubLaunchGuidesProvider`).
class ClubGuideService {
  /// Crée le service (base Firestore de l'app par défaut).
  ClubGuideService({FirebaseFirestore? firestore})
    : _db = firestore ?? appFirestore;

  final FirebaseFirestore _db;

  /// Enregistre [progress] pour [clubId] sous `guides.clubLaunch` (merge :
  /// les autres clubs et champs du profil sont conservés).
  Future<void> saveProgress({
    required String uid,
    required String clubId,
    required ClubGuideProgress progress,
  }) => _db.collection(ProjectConfig.usersCollection).doc(uid).set({
    FirestoreFields.guides: {
      FirestoreFields.clubLaunch: {clubId: progress.toMap()},
    },
  }, SetOptions(merge: true));
}
