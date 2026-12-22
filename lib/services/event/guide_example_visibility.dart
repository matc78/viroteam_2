import 'package:firebase_auth/firebase_auth.dart';
import 'package:viro_team_v2/models/club_event.dart';

/// `true` si [event] est l'exemple du guide de lancement d'un autre compte
/// que [viewerUid] : il ne s'affiche que chez son créateur.
bool isHiddenGuideExample(ClubEvent event, {required String? viewerUid}) =>
    event.isGuideExample && event.creatorId != viewerUid;

/// Visibilité de l'exemple du guide pour le compte connecté, appliquée là où
/// les flux planning écartent déjà les événements annulés.
abstract final class GuideExampleVisibility {
  /// Uid du compte connecté (remplaçable en test).
  static String? Function() currentUid = _firebaseUid;

  static String? _firebaseUid() => FirebaseAuth.instance.currentUser?.uid;

  /// Rétablit la lecture de l'uid Firebase (fin de test).
  static void reset() => currentUid = _firebaseUid;

  /// `true` si [event] doit être masqué au compte connecté.
  static bool isHiddenForCurrentViewer(ClubEvent event) =>
      event.isGuideExample &&
      isHiddenGuideExample(event, viewerUid: currentUid());

  /// `true` si [event] s'affiche dans le planning du compte connecté : pas
  /// annulé, sauf l'exemple du guide, montré annulé avant sa suppression.
  static bool isShownInPlanning(ClubEvent event) =>
      (!event.canceled || event.isGuideExample) &&
      !isHiddenForCurrentViewer(event);
}
