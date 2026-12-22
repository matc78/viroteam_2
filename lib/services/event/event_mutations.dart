import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:viro_team_v2/constants/firestore_fields.dart';
import 'package:viro_team_v2/features/club/models/club_activity_event.dart';
import 'package:viro_team_v2/services/club_activity_service.dart';
import 'package:viro_team_v2/services/event/event_date_helpers.dart';
import 'package:viro_team_v2/services/event/event_paths.dart';
import 'package:viro_team_v2/utils/calendar_days.dart';

/// Création, annulation et suppression d'événements. Annuler / supprimer
/// une série passe par la callable `applyEventSeriesLifecycle` (EventService).
class EventMutations {
  /// Crée le module de mutations événements.
  EventMutations({
    required EventPaths paths,
    required ClubActivityService activity,
  })  : _paths = paths,
        _activity = activity;

  final EventPaths _paths;
  final ClubActivityService _activity;

  /// Crée un ou plusieurs événements (récurrence hebdomadaire pour entraînements).
  ///
  /// [guideExample] : événement d'exemple du guide de lancement — une seule
  /// date (récurrence ignorée), marqué `guideExample`, sans entrée au journal.
  Future<int> createEvents({
    required String clubId,
    required String creatorId,
    required String type,
    required String title,
    required DateTime startDate,
    required List<String> teamIds,
    required List<String> teamMemberIds,
    required bool allTeams,
    List<String> excludedMemberIds = const [],
    String? location,
    String? startTime,
    String? endTime,
    String? meetingTime,
    String? meetingLocation,
    String? matchVenue,
    DateTime? recurrenceEndDate,
    bool importantReminder = false,
    bool guideExample = false,
  }) async {
    final dates = _recurrenceDates(
      startDate: startDate,
      recurrenceEndDate: guideExample ? null : recurrenceEndDate,
    );
    final seriesId =
        dates.length > 1 ? _paths.events(clubId).doc().id : null;

    final batch = _paths.db.batch();
    for (final date in dates) {
      final ref = _paths.events(clubId).doc();
      batch.set(ref, {
        FirestoreFields.type: type,
        FirestoreFields.title: title,
        FirestoreFields.location: location ?? '',
        FirestoreFields.teamIds: teamIds,
        FirestoreFields.allTeams: allTeams,
        FirestoreFields.date: Timestamp.fromDate(
          DateTime.utc(date.year, date.month, date.day),
        ),
        FirestoreFields.dateId: EventDateHelpers.dateIdFor(date),
        FirestoreFields.startTime: ?startTime,
        FirestoreFields.endTime: ?endTime,
        FirestoreFields.meetingTime: ?meetingTime,
        if (meetingLocation != null && meetingLocation.isNotEmpty)
          FirestoreFields.meetingLocation: meetingLocation,
        FirestoreFields.matchVenue: ?matchVenue,
        FirestoreFields.seriesId: ?seriesId,
        if (importantReminder) FirestoreFields.importantReminder: true,
        FirestoreFields.teamMemberIds: teamMemberIds,
        if (excludedMemberIds.isNotEmpty)
          FirestoreFields.excludedMemberIds: excludedMemberIds,
        FirestoreFields.rsvp: <String, String>{},
        FirestoreFields.creatorId: creatorId,
        FirestoreFields.canceled: false,
        if (guideExample) FirestoreFields.guideExample: true,
        FirestoreFields.createdAt: FieldValue.serverTimestamp(),
      });
    }
    if (!guideExample) {
      _activity.appendToBatch(
        batch: batch,
        clubId: clubId,
        type: ClubActivityTypes.eventsCreated,
        actorUid: creatorId,
        count: dates.length,
        summary: title,
      );
    }
    await batch.commit();
    return dates.length;
  }

  List<DateTime> _recurrenceDates({
    required DateTime startDate,
    DateTime? recurrenceEndDate,
  }) {
    final start = EventDateHelpers.startOfDay(startDate);
    if (recurrenceEndDate == null) return [start];

    final end = EventDateHelpers.startOfDay(recurrenceEndDate);
    if (end.isBefore(start)) return [start];

    final dates = <DateTime>[];
    var d = start;
    while (!d.isAfter(end) && dates.length < 52) {
      dates.add(d);
      d = addCalendarDays(d, 7);
    }
    return dates.isEmpty ? [start] : dates;
  }

  /// Modifie les infos d'une occurrence. Seuls les paramètres non nuls sont
  /// écrits (l'appelant ne passe que ce qui a changé) ; [clearMeetingLocation]
  /// supprime le lieu de RDV. Le trigger push prévient les convoqués
  /// (« reporté » si date / heure de début changent, sinon « modifié »).
  Future<void> updateEventDetails({
    required String clubId,
    required String eventId,
    String? title,
    DateTime? date,
    String? startTime,
    String? endTime,
    String? meetingTime,
    String? location,
    String? meetingLocation,
    bool clearMeetingLocation = false,
  }) async {
    final Object? meetingLocationValue =
        clearMeetingLocation ? FieldValue.delete() : meetingLocation;
    final update = <String, Object>{
      FirestoreFields.title: ?title,
      if (date != null) ...{
        FirestoreFields.date: Timestamp.fromDate(
          DateTime.utc(date.year, date.month, date.day),
        ),
        FirestoreFields.dateId: EventDateHelpers.dateIdFor(date),
      },
      FirestoreFields.startTime: ?startTime,
      FirestoreFields.endTime: ?endTime,
      FirestoreFields.meetingTime: ?meetingTime,
      FirestoreFields.location: ?location,
      FirestoreFields.meetingLocation: ?meetingLocationValue,
    };
    if (update.isEmpty) return;
    await _paths.events(clubId).doc(eventId).update(update);
  }

  /// Annule un événement (marque `canceled`). [guideExample] : pas d'entrée
  /// au journal d'activité (exemple du guide de lancement).
  Future<void> cancelEvent({
    required String clubId,
    required String eventId,
    String? title,
    bool guideExample = false,
  }) async {
    await _paths.events(clubId).doc(eventId).update({
      FirestoreFields.canceled: true,
    });
    if (guideExample) return;
    await _activity.log(
      clubId: clubId,
      type: ClubActivityTypes.eventCancelled,
      count: 1,
      summary: title?.trim() ?? '',
      eventId: eventId,
    );
  }

  /// Supprime définitivement un événement manuel (jamais un import fédération).
  /// Un exemple du guide ([guideExample] ou marqueur en base) ne laisse pas
  /// d'entrée au journal d'activité.
  Future<void> deleteEvent({
    required String clubId,
    required String eventId,
    String? title,
    bool guideExample = false,
  }) async {
    final ref = _paths.events(clubId).doc(eventId);
    final snap = await ref.get();
    if (!snap.exists) return;
    final data = snap.data();
    final source = (data?[FirestoreFields.source] as String?)?.trim() ?? '';
    if (source.isNotEmpty) {
      throw StateError('federation_event_not_deletable');
    }

    final batch = _paths.db.batch();
    batch.delete(ref);
    final isExample =
        guideExample || data?[FirestoreFields.guideExample] == true;
    if (!isExample) {
      _activity.appendToBatch(
        batch: batch,
        clubId: clubId,
        type: ClubActivityTypes.eventDeleted,
        count: 1,
        summary: title?.trim() ?? '',
        eventId: eventId,
      );
    }
    await batch.commit();
  }
}
