import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:viro_team_v2/constants/firestore_fields.dart';

/// Kinds de notices planning (écrits par les Functions FFVB).
abstract final class PlanningNoticeKinds {
  static const String applied = 'ffvb_applied';
  static const String restore = 'ffvb_restore';
}

/// Ligne de diff d’une notice planning.
class PlanningNoticeChange {
  const PlanningNoticeChange({
    required this.field,
    this.from,
    this.to,
  });

  final String field;
  final String? from;
  final String? to;

  /// Parse une entrée `changes[]` Firestore.
  factory PlanningNoticeChange.fromMap(Map<String, dynamic> data) {
    return PlanningNoticeChange(
      field: (data['field'] as String?)?.trim() ?? '',
      from: (data['from'] as String?)?.trim(),
      to: (data['to'] as String?)?.trim(),
    );
  }
}

/// Notice planning à acquitter (modif FFVB appliquée ou offre de rétablissement).
class PlanningNotice {
  const PlanningNotice({
    required this.id,
    required this.kind,
    required this.eventId,
    required this.teamId,
    required this.summary,
    required this.recipientMemberIds,
    required this.ackedBy,
    this.teamIds = const [],
    this.externalMatchId,
    this.opponentName,
    this.changes = const [],
    this.createdAt,
  });

  final String id;
  final String kind;
  final String eventId;
  final String teamId;
  final List<String> teamIds;
  final String? externalMatchId;
  final String? opponentName;
  final String summary;
  final List<PlanningNoticeChange> changes;
  final List<String> recipientMemberIds;
  final Map<String, DateTime> ackedBy;
  final DateTime? createdAt;

  /// True si [memberId] n’a pas encore acquitté.
  bool isPendingFor(String memberId) => !ackedBy.containsKey(memberId);

  /// True pour une offre de rétablissement d’un match annulé.
  bool get isRestore => kind == PlanningNoticeKinds.restore;

  /// Parse un document `planning_notices`.
  factory PlanningNotice.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const <String, dynamic>{};
    final changesRaw = data['changes'];
    final changes = <PlanningNoticeChange>[];
    if (changesRaw is List) {
      for (final entry in changesRaw) {
        if (entry is Map) {
          changes.add(
            PlanningNoticeChange.fromMap(Map<String, dynamic>.from(entry)),
          );
        }
      }
    }
    final ackedRaw = data[FirestoreFields.ackedBy];
    final ackedBy = <String, DateTime>{};
    if (ackedRaw is Map) {
      for (final entry in ackedRaw.entries) {
        final value = entry.value;
        if (value is Timestamp) {
          ackedBy[entry.key.toString()] = value.toDate();
        }
      }
    }
    final created = data[FirestoreFields.createdAt];
    return PlanningNotice(
      id: doc.id,
      kind: (data[FirestoreFields.kind] as String?)?.trim() ?? '',
      eventId: (data[FirestoreFields.eventId] as String?)?.trim() ?? '',
      teamId: (data[FirestoreFields.teamId] as String?)?.trim() ?? '',
      teamIds: ((data[FirestoreFields.teamIds] as List?) ?? const [])
          .map((e) => e.toString())
          .where((e) => e.isNotEmpty)
          .toList(),
      externalMatchId:
          (data[FirestoreFields.externalMatchId] as String?)?.trim(),
      opponentName: (data[FirestoreFields.opponentName] as String?)?.trim(),
      summary: (data[FirestoreFields.summary] as String?)?.trim() ?? '',
      changes: changes,
      recipientMemberIds:
          ((data[FirestoreFields.recipientMemberIds] as List?) ?? const [])
              .map((e) => e.toString())
              .where((e) => e.isNotEmpty)
              .toList(),
      ackedBy: ackedBy,
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }
}
