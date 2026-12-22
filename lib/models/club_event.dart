import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:viro_team_v2/constants/firestore_fields.dart';
import 'package:viro_team_v2/models/team_federation.dart';
import 'package:viro_team_v2/utils/calendar_days.dart';

/// Statut RSVP d'un membre sur un événement.
enum RsvpStatus {
  none,
  yes,
  maybe,
  no;

  static RsvpStatus fromString(String? value) => switch (value) {
    'yes' => RsvpStatus.yes,
    'maybe' => RsvpStatus.maybe,
    'no' => RsvpStatus.no,
    _ => RsvpStatus.none,
  };

  String get firestoreValue => switch (this) {
    RsvpStatus.yes => 'yes',
    RsvpStatus.maybe => 'maybe',
    RsvpStatus.no => 'no',
    RsvpStatus.none => 'none',
  };
}

/// Types d'événements club.
abstract final class EventTypes {
  static const String training = 'training';
  static const String match = 'match';
  static const String tournament = 'tournament';
  static const String meeting = 'meeting';

  /// Types sans équipe dédiée (pas de choix d'équipe à la création app).
  static bool isTeamless(String type) => type == other || type == meeting;
  static const String other = 'other';
}

/// Lieu du match : domicile ou extérieur.
abstract final class MatchVenues {
  static const String home = 'home';
  static const String away = 'away';

  static const String homeLocationLabel = 'Domicile';
}

class ClubEvent {
  const ClubEvent({
    required this.id,
    required this.clubId,
    required this.type,
    required this.title,
    required this.date,
    this.location,
    this.startTime,
    this.endTime,
    this.meetingTime,
    this.meetingLocation,
    this.matchVenue,
    this.teamIds = const [],
    this.allTeams = false,
    this.teamMemberIds = const [],
    this.excludedMemberIds = const [],
    this.rsvp = const {},
    this.rsvpUpdatedAt = const {},
    this.rsvpFirstAt = const {},
    this.seenAt = const {},
    this.legacyAttendance = const {},
    this.canceled = false,
    this.seriesId,
    this.source,
    this.opponentName,
    this.score,
    this.trainingFeedbackSentBy = const [],
    this.creatorId,
    this.isGuideExample = false,
  });

  final String id;
  final String clubId;
  final String type;
  final String title;
  final DateTime date;
  final String? location;
  final String? startTime;
  final String? endTime;
  final String? meetingTime;
  final String? meetingLocation;
  final String? matchVenue;
  final List<String> teamIds;
  final bool allTeams;
  final List<String> teamMemberIds;

  /// Joueurs retirés par le coach : ils ne voient pas l'événement.
  final List<String> excludedMemberIds;
  final Map<String, String> rsvp;

  /// Dernière modification RSVP par membre (`memberId` → date locale).
  final Map<String, DateTime> rsvpUpdatedAt;

  /// Première réponse RSVP par membre (`memberId` → date), écrite une fois.
  final Map<String, DateTime> rsvpFirstAt;

  /// Première vue de l'événement sur la home par membre (`memberId` → date).
  final Map<String, DateTime> seenAt;

  /// Réponses v1 (`attendance`) — utilisées si `rsvp` n'a pas d'entrée ; les
  /// entrées de l'ancien appel coach (`markedBy` / `markedAt`) sont ignorées.
  final Map<String, dynamic> legacyAttendance;
  final bool canceled;
  final String? seriesId;

  /// Origine d'un match synchronisé (`ffvb`), `null` si créé dans l'app.
  final String? source;

  /// Adversaire publié par la fédération.
  final String? opponentName;

  /// Score publié par la fédération (point de vue du club).
  final FederationMatchScore? score;

  /// Coachs ayant envoyé leur retour de séance (écrit par les Functions).
  final List<String> trainingFeedbackSentBy;

  /// Uid du compte qui a créé l'événement (`null` pour un import).
  final String? creatorId;

  /// `true` pour l'événement d'exemple du guide de lancement du club.
  final bool isGuideExample;

  /// `true` si [coachUid] a déjà envoyé son retour sur cet entraînement.
  bool trainingFeedbackSentByCoach(String coachUid) =>
      trainingFeedbackSentBy.contains(coachUid);

  /// `true` si date, heure et lieu viennent de la fédération (synchro).
  bool get isFederationSynced => source != null && source!.isNotEmpty;

  bool get isRecurringSeries => seriesId != null && seriesId!.isNotEmpty;

  RsvpStatus rsvpFor(String uid) => RsvpStatus.fromString(rsvp[uid]);

  /// `true` si le membre [memberId] a été retiré par le coach.
  bool isExcludedFor(String memberId) => excludedMemberIds.contains(memberId);

  /// `true` si [memberId] (id de la fiche membre) est convoqué.
  bool isInvitedAsPlayer(String memberId) => teamMemberIds.contains(memberId);

  /// Statut RSVP de [memberId] ; bascule sur l'`attendance` v1 si absent.
  RsvpStatus rsvpStatusForUser(String memberId) {
    final value = rsvp[memberId];
    if (value != null) return RsvpStatus.fromString(value);
    return _rsvpFromLegacyAttendance(legacyAttendance[memberId]);
  }

  /// Date du vote RSVP de [memberId].
  ///
  /// Retourne `null` sans réponse (statut `none`) ou sans timestamp associé.
  DateTime? rsvpUpdatedAtForUser(String memberId) {
    if (RsvpStatus.fromString(rsvp[memberId]) == RsvpStatus.none) return null;
    return rsvpUpdatedAt[memberId];
  }

  /// Date de la première réponse de [memberId] (réactivité).
  ///
  /// Retombe sur [rsvpUpdatedAt] pour les réponses antérieures à `rsvpFirstAt`.
  DateTime? firstRsvpAtForUser(String memberId) =>
      rsvpFirstAt[memberId] ?? rsvpUpdatedAt[memberId];

  /// Date à laquelle [memberId] a vu l'événement sur sa home, si connue.
  DateTime? seenAtForUser(String memberId) => seenAt[memberId];

  /// `true` si [memberId] n'a ni répondu ni encore vu l'événement.
  bool awaitsSeenBy(String memberId) =>
      rsvpStatusForUser(memberId) == RsvpStatus.none &&
      seenAtForUser(memberId) == null;

  static RsvpStatus _rsvpFromLegacyAttendance(dynamic entry) {
    // Appel coach (attendance avec markedBy/markedAt) ≠ RSVP joueur.
    if (entry is Map &&
        (entry.containsKey(FirestoreFields.markedBy) ||
            entry.containsKey(FirestoreFields.markedAt))) {
      return RsvpStatus.none;
    }
    final status = entry is Map
        ? entry[FirestoreFields.status] as String?
        : entry?.toString();
    return switch (status) {
      'present' || 'yes' => RsvpStatus.yes,
      'maybe' => RsvpStatus.maybe,
      'absent' || 'no' => RsvpStatus.no,
      _ => RsvpStatus.none,
    };
  }

  static String normalizeEventType(String? raw) {
    final t = raw?.trim().toLowerCase() ?? '';
    return switch (t) {
      'training' || 'entraînement' || 'entrainement' => EventTypes.training,
      'match' => EventTypes.match,
      'tournament' || 'tournoi' => EventTypes.tournament,
      'meeting' || 'réunion' || 'reunion' => EventTypes.meeting,
      'other' ||
      'autre' ||
      'évènement' ||
      'événement' ||
      'evenement' => EventTypes.other,
      _ => raw != null && raw.isNotEmpty ? raw : EventTypes.other,
    };
  }

  ({int yes, int no, int none}) get rsvpCounts => rsvpCountsExcluding({});

  /// Compteurs RSVP en excluant les coachs (et autres UIDs à ignorer).
  ///
  /// Un id = une entrée (clé unique : id de la fiche membre).
  ({int yes, int no, int none}) rsvpCountsExcluding(Set<String> excludeUids) {
    var yes = 0;
    var no = 0;
    var none = 0;
    for (final uid in playerMemberIds(excludeUids)) {
      switch (rsvpFor(uid)) {
        case RsvpStatus.yes:
          yes++;
        case RsvpStatus.no:
          no++;
        case RsvpStatus.maybe:
        case RsvpStatus.none:
          none++;
      }
    }
    return (yes: yes, no: no, none: none);
  }

  /// Joueurs convoqués sans les coachs d'équipe.
  List<String> playerMemberIds(Set<String> excludeCoachUids) =>
      teamMemberIds.where((id) => !excludeCoachUids.contains(id)).toList();

  bool get isUpcoming =>
      !canceled && !date.isBefore(_startOfDay(DateTime.now()));

  /// Jour calendaire de l'événement (indépendant du fuseau à la lecture).
  static DateTime calendarDateFromFirestore(Map<String, dynamic> data) {
    final dateId = data[FirestoreFields.dateId] as String?;
    if (dateId != null && RegExp(r'^\d{8}$').hasMatch(dateId)) {
      return DateTime(
        int.parse(dateId.substring(0, 4)),
        int.parse(dateId.substring(4, 6)),
        int.parse(dateId.substring(6, 8)),
      );
    }

    final ts = data[FirestoreFields.date] as Timestamp?;
    if (ts == null) return _startOfDay(DateTime.now());

    // Lecture en UTC, jamais dans le fuseau de l'appareil : l'écriture actuelle
    // est minuit UTC du jour (sinon J-1 dès UTC-3), l'ancienne minuit Europe
    // (22h/23h UTC la veille) → arrondi au jour UTC le plus proche.
    final utc = ts.toDate().toUtc();
    final utcDay = DateTime(utc.year, utc.month, utc.day);
    return utc.hour >= 12 ? addCalendarDays(utcDay, 1) : utcDay;
  }

  factory ClubEvent.fromFirestore({
    required String clubId,
    required DocumentSnapshot<Map<String, dynamic>> doc,
  }) {
    final data = doc.data() ?? {};
    final rsvpRaw = _asStringKeyedMap(data[FirestoreFields.rsvp]);
    final rsvpUpdatedAtRaw = _asStringKeyedMap(
      data[FirestoreFields.rsvpUpdatedAt],
    );
    final rsvpFirstAtRaw = _asStringKeyedMap(
      data[FirestoreFields.rsvpFirstAt],
    );
    final seenAtRaw = _asStringKeyedMap(data[FirestoreFields.seenAt]);
    final attendanceRaw = _asStringKeyedMap(data[FirestoreFields.attendance]);

    return ClubEvent(
      id: doc.id,
      clubId: clubId,
      type: normalizeEventType(data[FirestoreFields.type] as String?),
      title: data[FirestoreFields.title] as String? ?? '',
      date: calendarDateFromFirestore(data),
      location: data[FirestoreFields.location] as String?,
      startTime: data[FirestoreFields.startTime] as String?,
      endTime: data[FirestoreFields.endTime] as String?,
      meetingTime: data[FirestoreFields.meetingTime] as String?,
      meetingLocation: data[FirestoreFields.meetingLocation] as String?,
      matchVenue: data[FirestoreFields.matchVenue] as String?,
      teamIds:
          (data[FirestoreFields.teamIds] as List<dynamic>?)
              ?.whereType<String>()
              .toList() ??
          [],
      allTeams: data[FirestoreFields.allTeams] as bool? ?? false,
      teamMemberIds:
          (data[FirestoreFields.teamMemberIds] as List<dynamic>?)
              ?.whereType<String>()
              .toList() ??
          [],
      excludedMemberIds:
          (data[FirestoreFields.excludedMemberIds] as List<dynamic>?)
              ?.whereType<String>()
              .toList() ??
          [],
      rsvp: rsvpRaw.map((k, v) => MapEntry(k, v.toString())),
      rsvpUpdatedAt: _parseTimestampMap(rsvpUpdatedAtRaw),
      rsvpFirstAt: _parseTimestampMap(rsvpFirstAtRaw),
      seenAt: _parseTimestampMap(seenAtRaw),
      legacyAttendance: attendanceRaw,
      canceled: data[FirestoreFields.canceled] as bool? ?? false,
      seriesId: data[FirestoreFields.seriesId] as String?,
      source: data[FirestoreFields.source] as String?,
      opponentName: data[FirestoreFields.opponentName] as String?,
      score: FederationMatchScore.fromMap(data[FirestoreFields.score]),
      trainingFeedbackSentBy:
          (data[FirestoreFields.trainingFeedbackSentBy] as List<dynamic>?)
                  ?.whereType<String>()
                  .toList() ??
              const [],
      creatorId: data[FirestoreFields.creatorId] as String?,
      isGuideExample: data[FirestoreFields.guideExample] == true,
    );
  }

  /// Map string→valeur si [raw] est bien une map ; sinon vide (ignore un
  /// Timestamp / scalaire legacy mal placé sur `rsvpUpdatedAt`, `seenAt`…).
  static Map<String, dynamic> _asStringKeyedMap(Object? raw) {
    if (raw is! Map) return const {};
    return {
      for (final entry in raw.entries)
        if (entry.key is String) entry.key as String: entry.value,
    };
  }

  /// Map Firestore `memberId → Timestamp` → dates (valeurs invalides ignorées).
  static Map<String, DateTime> _parseTimestampMap(Map<String, dynamic> raw) {
    final result = <String, DateTime>{};
    for (final entry in raw.entries) {
      final value = entry.value;
      if (value is Timestamp) {
        result[entry.key] = value.toDate();
      } else if (value is DateTime) {
        result[entry.key] = value;
      }
    }
    return result;
  }

  static DateTime _startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);
}
