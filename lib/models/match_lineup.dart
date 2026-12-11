import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:viro_team_v2/constants/firestore_fields.dart';

/// Plus grande clé de case acceptée à la lecture (XV de rugby).
const int lineupMaxSlotKey = 15;

/// Placement d'une compo : membres par case (zones 1..6 au volley, postes
/// 1..N de la formation ailleurs), libéro (volley) et formation (hors volley).
@immutable
class LineupSlots {
  const LineupSlots({this.zones = const {}, this.liberoId, this.formationId});

  /// Compo vide.
  static const LineupSlots empty = LineupSlots();

  /// Id du membre par case (clés 1..N).
  final Map<int, String> zones;

  /// Id du libéro, hors des six zones (volley seulement).
  final String? liberoId;

  /// Formation choisie (ex. `foot11_433`) ; `null` = formation par défaut
  /// du sport (toujours `null` au volley).
  final String? formationId;

  /// Tous les membres placés, libéro compris.
  Set<String> get memberIds => {...zones.values, ?liberoId};

  /// Nombre de cases occupées (le libéro n'est pas compté).
  int get filledCount => zones.length;

  /// `true` si personne n'est placé (la formation n'est pas prise en compte).
  bool get isEmpty => zones.isEmpty && liberoId == null;

  /// Copie avec les champs fournis ([clearLibero] retire le libéro).
  LineupSlots copyWith({
    Map<int, String>? zones,
    String? liberoId,
    String? formationId,
    bool clearLibero = false,
  }) => LineupSlots(
    zones: zones ?? this.zones,
    liberoId: clearLibero ? null : (liberoId ?? this.liberoId),
    formationId: formationId ?? this.formationId,
  );

  /// Lit `slots`, `liberoId` et `formation` ; ignore les cases hors
  /// 1..[lineupMaxSlotKey] et les valeurs qui ne sont pas des ids non vides.
  factory LineupSlots.fromData(Map<String, dynamic> data) {
    final raw = data[FirestoreFields.slots];
    final zones = <int, String>{};
    if (raw is Map) {
      raw.forEach((key, value) {
        final zone = int.tryParse('$key');
        if (zone != null && zone >= 1 && zone <= lineupMaxSlotKey) {
          if (value is String && value.isNotEmpty) zones[zone] = value;
        }
      });
    }
    final libero = data[FirestoreFields.liberoId];
    final formation = data[FirestoreFields.formation];
    return LineupSlots(
      zones: zones,
      liberoId: libero is String && libero.isNotEmpty ? libero : null,
      formationId: formation is String && formation.isNotEmpty
          ? formation
          : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is LineupSlots &&
      other.liberoId == liberoId &&
      other.formationId == formationId &&
      mapEquals(other.zones, zones);

  @override
  int get hashCode => Object.hash(
    liberoId,
    formationId,
    Object.hashAll(zones.entries.map((e) => e.key ^ e.value.hashCode)),
  );
}

/// Champs Firestore `slots` (clés `"1"`..`"N"`), `liberoId` et `formation`
/// (null si absents).
Map<String, dynamic> lineupSlotsToFirestore(LineupSlots slots) => {
  FirestoreFields.slots: {
    for (final entry in slots.zones.entries) '${entry.key}': entry.value,
  },
  FirestoreFields.liberoId: slots.liberoId,
  FirestoreFields.formation: slots.formationId,
};

DateTime? _dateOrNull(Object? value) =>
    value is Timestamp ? value.toDate() : null;

/// Compo enregistrée dans la bibliothèque d'une équipe
/// (`teams/{teamId}/lineups/{lineupId}`).
class SavedLineup {
  const SavedLineup({
    required this.id,
    required this.name,
    required this.nameKey,
    this.slots = LineupSlots.empty,
    this.updatedAt,
  });

  final String id;
  final String name;

  /// Nom normalisé (minuscules, espaces réduits) pour détecter les doublons.
  final String nameKey;
  final LineupSlots slots;
  final DateTime? updatedAt;

  /// Lit un document `lineups/{lineupId}`.
  factory SavedLineup.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const <String, dynamic>{};
    return SavedLineup(
      id: doc.id,
      name: data[FirestoreFields.name] as String? ?? '',
      nameKey: data[FirestoreFields.nameKey] as String? ?? '',
      slots: LineupSlots.fromData(data),
      updatedAt: _dateOrNull(data[FirestoreFields.updatedAt]),
    );
  }
}

/// Compo proposée par un coach pour un match de son équipe
/// (`events/{eventId}/matchLineups/{teamId}/coachProposals/{coachUid}`).
///
/// Chaque coach a la sienne ; aucune ne fait foi pour le match. Elle n'est
/// écrite qu'à la soumission (les brouillons restent locaux).
class MatchLineup {
  const MatchLineup({
    required this.coachUid,
    this.slots = LineupSlots.empty,
    this.sourceLineupId,
    this.sourceLineupName,
    this.submittedAt,
  });

  /// Uid du coach auteur (id du document).
  final String coachUid;

  final LineupSlots slots;

  /// Compo enregistrée dont le coach est parti, si applicable.
  final String? sourceLineupId;
  final String? sourceLineupName;

  /// Date de la dernière soumission (`null` tant que le serveur n'a pas
  /// résolu l'horodatage).
  final DateTime? submittedAt;

  /// Lit un document `coachProposals/{coachUid}`.
  factory MatchLineup.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const <String, dynamic>{};
    return MatchLineup(
      coachUid: doc.id,
      slots: LineupSlots.fromData(data),
      sourceLineupId: data[FirestoreFields.sourceLineupId] as String?,
      sourceLineupName: data[FirestoreFields.sourceLineupName] as String?,
      submittedAt: _dateOrNull(data[FirestoreFields.updatedAt]),
    );
  }
}
