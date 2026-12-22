import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:viro_team_v2/constants/firestore_fields.dart';
import 'package:viro_team_v2/services/guide/club_guide_flow.dart';

/// Statut du guide de lancement pour un club.
enum ClubGuideStatus {
  inProgress('in_progress'),
  skipped('skipped'),
  completed('completed'),
  dismissed('dismissed');

  const ClubGuideStatus(this.storageValue);

  /// Valeur stockée dans `users/{uid}.guides.clubLaunch.{clubId}.status`.
  final String storageValue;

  /// Statut depuis sa valeur stockée ; inconnu → [skipped].
  static ClubGuideStatus fromStorage(Object? value) => ClubGuideStatus.values
      .firstWhere((s) => s.storageValue == value, orElse: () => skipped);
}

/// Avancement du guide de lancement d'un utilisateur pour un club.
class ClubGuideProgress {
  const ClubGuideProgress({
    required this.status,
    required this.step,
    this.teamId,
    this.startedAt,
    this.updatedAt,
    this.completedAt,
  });

  final ClubGuideStatus status;
  final ClubGuideStep step;

  /// Équipe utilisée par le guide (créée ou choisie à l'étape équipe).
  final String? teamId;
  final DateTime? startedAt;
  final DateTime? updatedAt;
  final DateTime? completedAt;

  /// Map Firestore (dates en `Timestamp`, champs nuls omis).
  Map<String, Object?> toMap() => {
    FirestoreFields.status: status.storageValue,
    FirestoreFields.step: step.storageValue,
    FirestoreFields.teamId: ?teamId,
    FirestoreFields.startedAt: ?_timestamp(startedAt),
    FirestoreFields.updatedAt: ?_timestamp(updatedAt),
    FirestoreFields.completedAt: ?_timestamp(completedAt),
  };

  /// Lit une entrée `clubLaunch.{clubId}` (valeurs inconnues tolérées).
  factory ClubGuideProgress.fromMap(Map<String, dynamic> map) =>
      ClubGuideProgress(
        status: ClubGuideStatus.fromStorage(map[FirestoreFields.status]),
        step: ClubGuideStep.fromStorage(map[FirestoreFields.step]),
        teamId: map[FirestoreFields.teamId] as String?,
        startedAt: _date(map[FirestoreFields.startedAt]),
        updatedAt: _date(map[FirestoreFields.updatedAt]),
        completedAt: _date(map[FirestoreFields.completedAt]),
      );

  /// Lit `users/{uid}.guides.clubLaunch` → avancement par `clubId`.
  static Map<String, ClubGuideProgress> parseClubLaunch(Object? guides) {
    if (guides is! Map) return const {};
    final clubLaunch = guides[FirestoreFields.clubLaunch];
    if (clubLaunch is! Map) return const {};
    return {
      for (final entry in clubLaunch.entries)
        if (entry.key is String && entry.value is Map)
          entry.key as String: ClubGuideProgress.fromMap(
            Map<String, dynamic>.from(entry.value as Map),
          ),
    };
  }

  static Timestamp? _timestamp(DateTime? date) =>
      date == null ? null : Timestamp.fromDate(date);

  static DateTime? _date(Object? value) =>
      value is Timestamp ? value.toDate() : null;
}
