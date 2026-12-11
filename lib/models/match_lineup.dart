import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:viro_team_v2/constants/firestore_fields.dart';

/// Placement d'une compo de volley : membres par zone (1..6) et libéro.
@immutable
class LineupSlots {
  const LineupSlots({this.zones = const {}, this.liberoId});

  /// Compo vide.
  static const LineupSlots empty = LineupSlots();

  /// Id du membre par zone (clés 1..6).
  final Map<int, String> zones;

  /// Id du libéro, hors des six zones.
  final String? liberoId;

  /// Tous les membres placés, libéro compris.
  Set<String> get memberIds => {...zones.values, ?liberoId};

  /// Nombre de zones occupées (le libéro n'est pas compté).
  int get filledCount => zones.length;

  /// Copie avec les champs fournis ([clearLibero] retire le libéro).
  LineupSlots copyWith({
    Map<int, String>? zones,
    String? liberoId,
    bool clearLibero = false,
  }) => LineupSlots(
    zones: zones ?? this.zones,
    liberoId: clearLibero ? null : (liberoId ?? this.liberoId),
  );

  /// Lit `slots` et `liberoId` ; ignore les zones hors 1..6 et les valeurs
  /// qui ne sont pas des ids non vides.
  factory LineupSlots.fromData(Map<String, dynamic> data) {
    final raw = data[FirestoreFields.slots];
    final zones = <int, String>{};
    if (raw is Map) {
      raw.forEach((key, value) {
        final zone = int.tryParse('$key');
        if (zone != null && zone >= 1 && zone <= 6) {
          if (value is String && value.isNotEmpty) zones[zone] = value;
        }
      });
    }
    final libero = data[FirestoreFields.liberoId];
    return LineupSlots(
      zones: zones,
      liberoId: libero is String && libero.isNotEmpty ? libero : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is LineupSlots &&
      other.liberoId == liberoId &&
      mapEquals(other.zones, zones);

  @override
  int get hashCode => Object.hash(
    liberoId,
    Object.hashAll(zones.entries.map((e) => e.key ^ e.value.hashCode)),
  );
}

/// Champs Firestore `slots` (clés `"1"`..`"6"`) et `liberoId` (null si absent).
Map<String, dynamic> lineupSlotsToFirestore(LineupSlots slots) => {
  FirestoreFields.slots: {
    for (final entry in slots.zones.entries) '${entry.key}': entry.value,
  },
  FirestoreFields.liberoId: slots.liberoId,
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
