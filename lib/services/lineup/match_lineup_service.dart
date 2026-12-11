import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:viro_team_v2/constants/firestore_fields.dart';
import 'package:viro_team_v2/models/match_lineup.dart';
import 'package:viro_team_v2/services/lineup/lineup_logic.dart';
import 'package:viro_team_v2/services/lineup/lineup_paths.dart';
import 'package:viro_team_v2/utils/firestore_instance.dart';

/// Résultat d'un enregistrement de compo nommée (création ou mise à jour).
enum SaveLineupResult {
  /// Aucune compo du même `nameKey` : document créé.
  created,

  /// Une compo du même `nameKey` existait déjà : document mis à jour.
  updated,
}

/// Contrat d'accès aux compos (Firestore ou faux en mémoire pour les tests).
abstract interface class MatchLineupApi {
  /// Compos enregistrées de l'équipe, triées par `updatedAt` décroissant.
  Stream<List<SavedLineup>> watchSaved({
    required String clubId,
    required String teamId,
  });

  /// Première compo de l'équipe dont le `nameKey` vaut [nameKey], ou `null`.
  Future<SavedLineup?> findByNameKey({
    required String clubId,
    required String teamId,
    required String nameKey,
  });

  /// Enregistre [slots] sous [name] (création ou mise à jour par `nameKey`).
  Future<SaveLineupResult> saveNamed({
    required String clubId,
    required String teamId,
    required String uid,
    required String name,
    required LineupSlots slots,
  });

  /// Supprime la compo enregistrée [lineupId] de l'équipe.
  Future<void> deleteSaved({
    required String clubId,
    required String teamId,
    required String lineupId,
  });

  /// Propositions soumises par les coachs de [teamId] pour le match.
  Stream<List<MatchLineup>> watchProposals({
    required String clubId,
    required String eventId,
    required String teamId,
  });

  /// Soumet la proposition du coach [uid] (remplacement complet).
  Future<void> submitProposal({
    required String clubId,
    required String eventId,
    required String teamId,
    required String uid,
    required LineupSlots slots,
    String? sourceLineupId,
    String? sourceLineupName,
  });
}

/// Accès Firestore aux compos enregistrées d'une équipe et à la compo d'un
/// match.
class MatchLineupService implements MatchLineupApi {
  /// Crée le service (Firestore app par défaut).
  MatchLineupService({FirebaseFirestore? firestore})
    : _paths = LineupPaths(firestore ?? appFirestore);

  final LineupPaths _paths;

  /// Compos enregistrées de l'équipe, triées par `updatedAt` décroissant.
  @override
  Stream<List<SavedLineup>> watchSaved({
    required String clubId,
    required String teamId,
  }) => _paths
      .saved(clubId, teamId)
      .orderBy(FirestoreFields.updatedAt, descending: true)
      .snapshots()
      .map((snap) => snap.docs.map(SavedLineup.fromFirestore).toList());

  /// Première compo de l'équipe dont le `nameKey` vaut [nameKey], ou `null`.
  @override
  Future<SavedLineup?> findByNameKey({
    required String clubId,
    required String teamId,
    required String nameKey,
  }) async {
    final snap = await _paths
        .saved(clubId, teamId)
        .where(FirestoreFields.nameKey, isEqualTo: nameKey)
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return null;
    return SavedLineup.fromFirestore(snap.docs.first);
  }

  /// Enregistre [slots] sous [name] (trim) : met à jour la compo de même
  /// `nameKey` si elle existe, sinon en crée une. Retourne
  /// [SaveLineupResult.created] ou [SaveLineupResult.updated].
  @override
  Future<SaveLineupResult> saveNamed({
    required String clubId,
    required String teamId,
    required String uid,
    required String name,
    required LineupSlots slots,
  }) async {
    final trimmedName = name.trim();
    final nameKey = lineupNameKey(name);
    final existing = await findByNameKey(
      clubId: clubId,
      teamId: teamId,
      nameKey: nameKey,
    );
    final slotFields = lineupSlotsToFirestore(slots);
    final now = FieldValue.serverTimestamp();

    if (existing != null) {
      await _paths.saved(clubId, teamId).doc(existing.id).update({
        FirestoreFields.name: trimmedName,
        ...slotFields,
        FirestoreFields.updatedBy: uid,
        FirestoreFields.updatedAt: now,
      });
      return SaveLineupResult.updated;
    }

    await _paths.saved(clubId, teamId).add({
      FirestoreFields.name: trimmedName,
      FirestoreFields.nameKey: nameKey,
      ...slotFields,
      FirestoreFields.createdBy: uid,
      FirestoreFields.updatedBy: uid,
      FirestoreFields.createdAt: now,
      FirestoreFields.updatedAt: now,
    });
    return SaveLineupResult.created;
  }

  /// Supprime la compo enregistrée [lineupId] de l'équipe.
  @override
  Future<void> deleteSaved({
    required String clubId,
    required String teamId,
    required String lineupId,
  }) => _paths.saved(clubId, teamId).doc(lineupId).delete();

  /// Propositions soumises par les coachs de [teamId] pour le match.
  @override
  Stream<List<MatchLineup>> watchProposals({
    required String clubId,
    required String eventId,
    required String teamId,
  }) => _paths
      .proposals(clubId, eventId, teamId)
      .snapshots()
      .map((snap) => snap.docs.map(MatchLineup.fromFirestore).toList());

  /// Écrit la proposition du coach [uid] (remplacement complet, sans
  /// merge) : cases vidées et sources absentes disparaissent du document.
  @override
  Future<void> submitProposal({
    required String clubId,
    required String eventId,
    required String teamId,
    required String uid,
    required LineupSlots slots,
    String? sourceLineupId,
    String? sourceLineupName,
  }) => _paths.proposals(clubId, eventId, teamId).doc(uid).set({
    ...lineupSlotsToFirestore(slots),
    FirestoreFields.updatedBy: uid,
    FirestoreFields.updatedAt: FieldValue.serverTimestamp(),
    FirestoreFields.sourceLineupId: sourceLineupId,
    FirestoreFields.sourceLineupName: sourceLineupName,
  });
}
