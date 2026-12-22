import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:viro_team_v2/constants/firestore_fields.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/club_member.dart';
import 'package:viro_team_v2/services/club_activity_service.dart';
import 'package:viro_team_v2/services/event/event_date_helpers.dart';
import 'package:viro_team_v2/services/event/event_day_queries.dart';
import 'package:viro_team_v2/services/event/event_mutations.dart';
import 'package:viro_team_v2/services/event/event_paths.dart';
import 'package:viro_team_v2/services/event/event_rsvp_operations.dart';
import 'package:viro_team_v2/services/event/event_upcoming_queries.dart';
import 'package:viro_team_v2/utils/cloud_callable.dart';
import 'package:viro_team_v2/utils/firestore_instance.dart';

/// Façade événements club : planning, RSVP, création / annulation.
///
/// L'implémentation est découpée dans `lib/services/event/` ; l'API publique
/// reste stable pour les call sites (`eventServiceProvider`, `EventService()`).
class EventService {
  /// Crée le service événements (Firestore app + Functions europe-west1).
  EventService({
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
    ClubActivityService? activityService,
  })  : _db = firestore ?? appFirestore,
        _functions = functions ??
            FirebaseFunctions.instanceFor(region: 'europe-west1'),
        _activity =
            activityService ?? ClubActivityService(firestore: firestore) {
    final paths = EventPaths(_db);
    _rsvp = EventRsvpOperations(paths: paths, functions: _functions);
    _upcoming = EventUpcomingQueries(paths: paths);
    _day = EventDayQueries(paths: paths);
    _mutations = EventMutations(paths: paths, activity: _activity);
  }

  final FirebaseFirestore _db;
  final FirebaseFunctions _functions;
  final ClubActivityService _activity;

  late final EventRsvpOperations _rsvp;
  late final EventUpcomingQueries _upcoming;
  late final EventDayQueries _day;
  late final EventMutations _mutations;

  /// Fenêtre « Planning à venir » : 14 jours calendaires à partir d'aujourd'hui.
  static const int upcomingPlanningHorizonDays =
      EventDateHelpers.upcomingPlanningHorizonDays;

  /// Même jour calendaire (fuseau local).
  static bool sameCalendarDay(DateTime a, DateTime b) =>
      EventDateHelpers.sameCalendarDay(a, b);

  /// Identifiant jour `yyyyMMdd` (local).
  static String dateIdFor(DateTime day) => EventDateHelpers.dateIdFor(day);

  /// Indique si [eventDate] est dans la fenêtre planning à venir.
  static bool isWithinUpcomingPlanningWindow(DateTime eventDate) =>
      EventDateHelpers.isWithinUpcomingPlanningWindow(eventDate);

  /// Comparaison chronologique (date croissante).
  static int compareByDate(ClubEvent a, ClubEvent b) =>
      EventDateHelpers.compareByDate(a, b);

  /// Copie triée par date croissante.
  static List<ClubEvent> sortedByDate(Iterable<ClubEvent> events) =>
      EventDateHelpers.sortedByDate(events);

  /// Événements à venir où [memberId] (id de fiche) est convoqué.
  Stream<List<ClubEvent>> watchUpcomingEventsForClub({
    required String clubId,
    required String memberId,
  }) =>
      _upcoming.watchUpcomingEventsForClub(
        clubId: clubId,
        memberId: memberId,
      );

  /// Événements des équipes où [authUid] est coach (hors convocation joueur).
  Stream<List<ClubEvent>> watchUpcomingEventsAsCoach({
    required String clubId,
    required String authUid,
  }) =>
      _upcoming.watchUpcomingEventsAsCoach(
        clubId: clubId,
        authUid: authUid,
      );

  /// Joueur convoqué + entraînements des équipes coachées (fiche
  /// `members/{authUid}`).
  Stream<List<ClubEvent>> watchUpcomingEventsForClubMember({
    required String clubId,
    required String authUid,
  }) =>
      _upcoming.watchUpcomingEventsForClubMember(
        clubId: clubId,
        authUid: authUid,
      );

  /// Événements des équipes du joueur [memberId] (compat. v1 : `teamIds` /
  /// `teamName`).
  Stream<List<ClubEvent>> watchUpcomingEventsForPlayerTeams({
    required String clubId,
    required String memberId,
  }) =>
      _upcoming.watchUpcomingEventsForPlayerTeams(
        clubId: clubId,
        memberId: memberId,
      );

  /// Événements à venir de l'équipe [teamId] (bande d'équipe de la fiche
  /// club), lisibles par un membre comme par un parent.
  Stream<List<ClubEvent>> watchUpcomingTeamEvents({
    required String clubId,
    required String teamId,
  }) =>
      _upcoming.watchUpcomingTeamEvents(clubId: clubId, teamId: teamId);

  /// Événements à venir visibles par un parent (équipes de l'enfant, hors
  /// ceux dont l'enfant [childMemberId] a été retiré).
  Stream<List<ClubEvent>> watchUpcomingEventsForGuardian({
    required String clubId,
    required List<String> childTeamIds,
    String? childMemberId,
  }) =>
      _upcoming.watchUpcomingEventsForGuardian(
        clubId: clubId,
        childTeamIds: childTeamIds,
        childMemberId: childMemberId,
      );

  /// Aperçu club côté parent : prochain à venir, sinon plus récent passé.
  Future<ClubEvent?> getHighlightEventForGuardian({
    required String clubId,
    required List<String> childTeamIds,
  }) =>
      _day.getHighlightEventForGuardian(
        clubId: clubId,
        childTeamIds: childTeamIds,
      );

  /// Convocation d’une fiche cible uniquement (pas de fusion coach / séniors).
  Stream<List<ClubEvent>> watchEventsForTargetMember({
    required String clubId,
    required String memberId,
  }) =>
      _upcoming.watchEventsForTargetMember(
        clubId: clubId,
        memberId: memberId,
      );

  /// Événements à venir pour un membre, tous ses clubs (spec home globale).
  Stream<List<ClubEvent>> watchUpcomingEventsForUser({
    required List<String> clubIds,
    required String authUid,
  }) =>
      _upcoming.watchUpcomingEventsForUser(
        clubIds: clubIds,
        authUid: authUid,
      );

  /// Tous les événements d'un jour (vue planning club).
  Stream<List<ClubEvent>> watchClubEventsOnDay({
    required String clubId,
    required DateTime day,
  }) =>
      _day.watchClubEventsOnDay(clubId: clubId, day: day);

  /// Événements du club entre [start] inclus et [endExclusive] exclu
  /// (vues semaine / mois du planning club).
  Stream<List<ClubEvent>> watchClubEventsInRange({
    required String clubId,
    required DateTime start,
    required DateTime endExclusive,
  }) =>
      _day.watchClubEventsInRange(
        clubId: clubId,
        start: start,
        endExclusive: endExclusive,
      );

  /// Vues semaine / mois d'un parent sans fiche (équipes de l'enfant).
  Stream<List<ClubEvent>> watchGuardianEventsInRange({
    required String clubId,
    required List<String> childTeamIds,
    String? childMemberId,
    required DateTime start,
    required DateTime endExclusive,
  }) =>
      _day.watchGuardianEventsInRange(
        clubId: clubId,
        childTeamIds: childTeamIds,
        childMemberId: childMemberId,
        start: start,
        endExclusive: endExclusive,
      );

  /// Première date d'événement du club (lecture globale : membres uniquement).
  ///
  /// Pour un parent sans fiche, utiliser [getFirstEventDateForTeams].
  Future<DateTime?> getFirstEventDate(String clubId) =>
      _day.getFirstEventDate(clubId);

  /// Première date d'événement parmi [teamIds] (chemin parent / rules).
  Future<DateTime?> getFirstEventDateForTeams({
    required String clubId,
    required List<String> teamIds,
  }) =>
      _day.getFirstEventDateForTeams(clubId: clubId, teamIds: teamIds);

  /// Crée un ou plusieurs événements (récurrence hebdomadaire pour entraînements).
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
  }) =>
      _mutations.createEvents(
        clubId: clubId,
        creatorId: creatorId,
        type: type,
        title: title,
        startDate: startDate,
        teamIds: teamIds,
        teamMemberIds: teamMemberIds,
        allTeams: allTeams,
        excludedMemberIds: excludedMemberIds,
        location: location,
        startTime: startTime,
        endTime: endTime,
        meetingTime: meetingTime,
        meetingLocation: meetingLocation,
        matchVenue: matchVenue,
        recurrenceEndDate: recurrenceEndDate,
        importantReminder: importantReminder,
        guideExample: guideExample,
      );

  /// Modifie les infos d'une occurrence (seuls les champs non nuls sont écrits).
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
  }) =>
      _mutations.updateEventDetails(
        clubId: clubId,
        eventId: eventId,
        title: title,
        date: date,
        startTime: startTime,
        endTime: endTime,
        meetingTime: meetingTime,
        location: location,
        meetingLocation: meetingLocation,
        clearMeetingLocation: clearMeetingLocation,
      );

  /// Annule un événement (marque `canceled`) ; [guideExample] : sans journal.
  Future<void> cancelEvent({
    required String clubId,
    required String eventId,
    String? title,
    bool guideExample = false,
  }) =>
      _mutations.cancelEvent(
        clubId: clubId,
        eventId: eventId,
        title: title,
        guideExample: guideExample,
      );

  /// Annule tous les événements d'une série récurrente (callable : une seule
  /// push récap à l'audience). Retourne le nombre d'occurrences annulées.
  Future<int> cancelEventSeries({
    required String clubId,
    required String seriesId,
    String? title,
  }) =>
      _applySeriesLifecycle(
        clubId: clubId,
        seriesId: seriesId,
        action: 'cancel',
        title: title,
      );

  Future<int> _applySeriesLifecycle({
    required String clubId,
    required String seriesId,
    required String action,
    String? title,
  }) async {
    final result = await _functions
        .httpsCallable(cloudCallableName('applyEventSeriesLifecycle'))
        .call<Map<String, dynamic>>(<String, dynamic>{
      'clubId': clubId,
      'seriesId': seriesId,
      'action': action,
      if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
    });
    return (result.data['count'] as num?)?.toInt() ?? 0;
  }

  /// Supprime définitivement un événement manuel (pas un import fédération) ;
  /// [guideExample] : sans journal.
  Future<void> deleteEvent({
    required String clubId,
    required String eventId,
    String? title,
    bool guideExample = false,
  }) =>
      _mutations.deleteEvent(
        clubId: clubId,
        eventId: eventId,
        title: title,
        guideExample: guideExample,
      );

  /// Id de l'événement d'exemple du guide créé par [creatorId], s'il existe.
  Future<String?> findGuideExampleEventId({
    required String clubId,
    required String creatorId,
  }) async {
    final snap = await EventPaths(_db)
        .events(clubId)
        .where(FirestoreFields.guideExample, isEqualTo: true)
        .where(FirestoreFields.creatorId, isEqualTo: creatorId)
        .limit(1)
        .get();
    return snap.docs.isEmpty ? null : snap.docs.first.id;
  }

  /// Supprime les occurrences manuelles du jour et à venir d'une série
  /// (callable : une seule push récap ; les passées gardent leur historique).
  Future<int> deleteEventSeries({
    required String clubId,
    required String seriesId,
    String? title,
  }) =>
      _applySeriesLifecycle(
        clubId: clubId,
        seriesId: seriesId,
        action: 'delete',
        title: title,
      );

  /// Charge un événement par id (null si absent / annulé hors lecture).
  Future<ClubEvent?> getEvent({
    required String clubId,
    required String eventId,
  }) =>
      _day.getEvent(clubId: clubId, eventId: eventId);

  /// Enregistre le RSVP de [uid] (memberId cible : soi ou enfant).
  ///
  /// [viaCallable] : parent pour un enfant (rules : clé du connecté seulement).
  Future<void> updateRsvp({
    required String clubId,
    required String eventId,
    required String uid,
    required RsvpStatus status,
    required ClubEvent event,
    bool viaCallable = false,
  }) =>
      _rsvp.updateRsvp(
        clubId: clubId,
        eventId: eventId,
        uid: uid,
        status: status,
        event: event,
        viaCallable: viaCallable,
      );

  /// Marque l'événement comme vu par [audienceId] (soi ou enfant).
  Future<void> markSeen({
    required String clubId,
    required String eventId,
    required String audienceId,
    bool viaCallable = false,
  }) =>
      _rsvp.markSeen(
        clubId: clubId,
        eventId: eventId,
        audienceId: audienceId,
        viaCallable: viaCallable,
      );

  /// Stream de la fiche `members/{memberId}` (soi : [memberId] = authUid).
  Stream<ClubMember?> watchClubMember({
    required String clubId,
    required String memberId,
  }) =>
      _rsvp.watchClubMember(clubId: clubId, memberId: memberId);

  /// Prochain événement à venir, ou le plus récent passé (aperçu club).
  Future<ClubEvent?> getHighlightEventForClub(String clubId) =>
      _day.getHighlightEventForClub(clubId);

  /// Retire ([excludeIds]) / réintègre ([reintegrateIds]) des joueurs convoqués
  /// via la callable `updateEventConvocations`. [following] : aussi les
  /// occurrences suivantes de la série. Retourne le nombre d'événements modifiés.
  Future<int> updateConvocations({
    required String clubId,
    required String eventId,
    required List<String> excludeIds,
    required List<String> reintegrateIds,
    bool following = false,
  }) =>
      _rsvp.updateConvocations(
        clubId: clubId,
        eventId: eventId,
        excludeIds: excludeIds,
        reintegrateIds: reintegrateIds,
        following: following,
      );

  /// Ajoute un convoqué aux événements à venir d'une équipe.
  Future<void> addAudienceToUpcomingTeamEvents({
    required String clubId,
    required String teamId,
    required String audienceId,
  }) =>
      _rsvp.addAudienceToUpcomingTeamEvents(
        clubId: clubId,
        teamId: teamId,
        audienceId: audienceId,
      );

  /// Retire un convoqué des événements à venir (et clé RSVP orpheline).
  Future<void> removeAudienceFromUpcomingTeamEvents({
    required String clubId,
    required String teamId,
    required String audienceId,
  }) =>
      _rsvp.removeAudienceFromUpcomingTeamEvents(
        clubId: clubId,
        teamId: teamId,
        audienceId: audienceId,
      );
}
