import 'package:flutter/material.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club_setup/services/french_address_service.dart';
import 'package:viro_team_v2/features/planning/utils/add_event_helpers.dart';
import 'package:viro_team_v2/models/club.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/club_member.dart';
import 'package:viro_team_v2/models/club_team.dart';
import 'package:viro_team_v2/services/event_service.dart';

/// Contrôleur du formulaire « nouvel événement » (état, validation, création).
///
/// Possède les [TextEditingController] et notifie les écouteurs via
/// [ChangeNotifier]. À disposer avec le State de l’écran.
class AddEventFormController extends ChangeNotifier {
  /// Crée le contrôleur avec une date initiale (jour courant si absente).
  AddEventFormController({DateTime? initialDate}) {
    final now = DateTime.now();
    date = initialDate ?? DateTime(now.year, now.month, now.day);
    titleController.addListener(_onFormFieldEdited);
    locationController.addListener(_onFormFieldEdited);
    awayCityController.addListener(_onFormFieldEdited);
    awayPostalController.addListener(_onFormFieldEdited);
    awayAddressController.addListener(_onFormFieldEdited);
  }

  final TextEditingController locationController = TextEditingController();
  final TextEditingController titleController = TextEditingController();
  final TextEditingController awayCityController = TextEditingController();
  final TextEditingController awayPostalController = TextEditingController();
  final TextEditingController awayAddressController = TextEditingController();
  final FrenchAddressService addressService = FrenchAddressService();

  String type = EventTypes.training;
  String? teamId;
  late DateTime date;
  TimeOfDay start = const TimeOfDay(hour: 18, minute: 0);
  TimeOfDay end = const TimeOfDay(hour: 19, minute: 30);
  TimeOfDay meetingTime = const TimeOfDay(hour: 17, minute: 30);

  /// True dès que le coach ajuste manuellement l'heure de RDV.
  bool meetingTimeManuallyEdited = false;
  String? matchVenue;
  bool isRecurring = false;
  DateTime? recurrenceEndDate;

  /// Rappel 7 jours avant ; coché d’office pour un tournoi ou une réunion.
  bool importantReminder = false;

  /// True dès que le coach coche / décoche lui-même le rappel J-7.
  bool importantReminderManuallyEdited = false;
  bool saving = false;

  /// Événement d'exemple du guide de lancement (sans notification ni série).
  bool guideExample = false;

  /// Pré-remplit un entraînement d'exemple demain pour [teamId] (guide).
  void prefillGuideExample({required String? teamId}) {
    final now = DateTime.now();
    guideExample = true;
    type = EventTypes.training;
    this.teamId = teamId;
    date = DateTime(now.year, now.month, now.day + 1);
    isRecurring = false;
    recurrenceEndDate = null;
  }

  /// Vrai dès qu'un choix est fait par le coach (hors préremplissages).
  bool _userEdited = false;

  /// Formulaire modifié par le coach : texte saisi ou choix changé.
  /// Sert à confirmer l'abandon avant de quitter l'écran.
  bool get hasUserEdits =>
      _userEdited ||
      titleController.text.trim().isNotEmpty ||
      locationController.text.trim().isNotEmpty ||
      awayCityController.text.trim().isNotEmpty ||
      awayPostalController.text.trim().isNotEmpty ||
      awayAddressController.text.trim().isNotEmpty;
  int? selectedLocationIndex;
  int? selectedMeetingLocationIndex;
  bool locationDefaultsApplied = false;

  /// Types sans équipe : convoque tout le club (sinon [audienceTeamIds]).
  bool audienceWholeClub = true;

  /// Types sans équipe : équipes convoquées quand [audienceWholeClub] est faux.
  final Set<String> audienceTeamIds = {};

  /// Match : joueurs de l'équipe décochés par le coach (non convoqués) ;
  /// les sparrings de l'équipe le sont par défaut.
  final Set<String> excludedPlayerIds = {};

  /// Sparrings par id d'équipe (`teams.sparringIds`), pour décocher par
  /// défaut les sparrings d'un match. Renseigné par [setKnownTeams].
  final Map<String, Set<String>> _sparringIdsByTeam = {};

  /// Mémorise les équipes du club (sparrings) sans notifier : appelé au build.
  /// Les sparrings de l'équipe courante sont décochés dès que l'équipe est
  /// connue, tant que l'utilisateur n'a rien coché lui-même.
  void setKnownTeams(List<ClubTeam> teams) {
    final firstLoad = _sparringIdsByTeam.isEmpty;
    _sparringIdsByTeam
      ..clear()
      ..addAll({for (final team in teams) team.id: team.sparringIds.toSet()});
    if (firstLoad && excludedPlayerIds.isEmpty) _resetExcludedPlayers();
  }

  /// Réinitialise les décochés : sparrings de l'équipe pour un match, sinon
  /// personne.
  void _resetExcludedPlayers() {
    excludedPlayerIds.clear();
    if (isMatch && teamId != null) {
      excludedPlayerIds.addAll(_sparringIdsByTeam[teamId] ?? const {});
    }
  }

  /// Vrai si le type courant est un match.
  bool get isMatch => type == EventTypes.match;

  /// Vrai si le type courant est un entraînement.
  bool get isTraining => type == EventTypes.training;

  /// Match extérieur → saisie adresse FR ; sinon liste des lieux du club.
  bool get useAwayLocationField => isMatch && matchVenue == MatchVenues.away;

  void _onFormFieldEdited() => notifyListeners();

  /// Applique une seule fois le lieu par défaut (siège ou premier lieu).
  void applyLocationDefaults(Club club) {
    if (locationDefaultsApplied) return;
    locationDefaultsApplied = true;
    final index = addEventDefaultLocationIndex(club);
    if (index >= 0) {
      selectedLocationIndex = index;
      selectedMeetingLocationIndex = index;
    }
    notifyListeners();
  }

  /// Sélectionne la première équipe triée si aucune n’est encore choisie.
  void ensureDefaultTeam(List<ClubTeam> sortedTeams) {
    if (teamId != null || sortedTeams.isEmpty || EventTypes.isTeamless(type)) {
      return;
    }
    teamId = sortedTeams.first.id;
    _resetExcludedPlayers();
    notifyListeners();
  }

  /// Met à jour le type et réinitialise les champs dépendants.
  void onTypeChanged(String? value) {
    _userEdited = true;
    final nextType = value ?? EventTypes.training;
    type = nextType;
    if (EventTypes.isTeamless(nextType)) teamId = null;
    _resetExcludedPlayers();
    if (!importantReminderManuallyEdited) {
      importantReminder = addEventImportantByDefault(nextType);
    }
    if (nextType == EventTypes.match) {
      isRecurring = false;
      recurrenceEndDate = null;
      matchVenue = MatchVenues.home;
      locationController.clear();
      clearAwayAddressFields();
    } else {
      matchVenue = null;
      clearAwayAddressFields();
    }
    notifyListeners();
  }

  /// Convoque tout le club ([wholeClub]) ou une sélection d'équipes.
  void setAudienceWholeClub(bool wholeClub) {
    _userEdited = true;
    audienceWholeClub = wholeClub;
    notifyListeners();
  }

  /// Ajoute / retire [teamId] des équipes convoquées.
  void toggleAudienceTeam(String teamId) {
    _userEdited = true;
    if (!audienceTeamIds.remove(teamId)) audienceTeamIds.add(teamId);
    notifyListeners();
  }

  /// Vrai si le match a des joueurs ([matchPlayerIds]) mais tous décochés.
  bool _noPlayerConvoked(List<String> matchPlayerIds) =>
      isMatch &&
      matchPlayerIds.isNotEmpty &&
      matchPlayerIds.every(excludedPlayerIds.contains);

  /// Vrai si un type sans équipe n'a encore aucun convoqué choisi.
  bool get _missingAudienceTeams =>
      EventTypes.isTeamless(type) &&
      !audienceWholeClub &&
      audienceTeamIds.isEmpty;

  /// Met à jour domicile / extérieur et nettoie le lieu si besoin.
  void onMatchVenueChanged(String? venue) {
    _userEdited = true;
    matchVenue = venue;
    if (venue == MatchVenues.home) {
      locationController.clear();
      clearAwayAddressFields();
    }
    notifyListeners();
  }

  /// Vide les champs d’adresse match extérieur.
  void clearAwayAddressFields() {
    awayCityController.clear();
    awayPostalController.clear();
    awayAddressController.clear();
  }

  /// Met à jour l’heure de début et recalcule le RDV si non édité manuellement.
  void setStartTime(TimeOfDay value) {
    _userEdited = true;
    start = value;
    if (!meetingTimeManuallyEdited) {
      meetingTime = addEventMeetingTimeFromStart(value);
    }
    notifyListeners();
  }

  /// Met à jour l’heure de fin.
  void setEndTime(TimeOfDay value) {
    _userEdited = true;
    end = value;
    notifyListeners();
  }

  /// Met à jour l’heure de RDV (marque comme édition manuelle).
  void setMeetingTime(TimeOfDay value) {
    _userEdited = true;
    meetingTimeManuallyEdited = true;
    meetingTime = value;
    notifyListeners();
  }

  /// Met à jour la date de l’événement et bornes la fin de récurrence.
  void setDate(DateTime value, {Club? club}) {
    _userEdited = true;
    date = value;
    if (recurrenceEndDate != null && recurrenceEndDate!.isBefore(date)) {
      recurrenceEndDate = addEventSeasonRecurrenceEnd(club, date);
    }
    notifyListeners();
  }

  /// Active / désactive la récurrence hebdo (préremplit la fin de saison).
  void setRecurring(bool value, {Club? club}) {
    _userEdited = true;
    isRecurring = value;
    if (value && recurrenceEndDate == null) {
      recurrenceEndDate = addEventSeasonRecurrenceEnd(club, date);
    }
    notifyListeners();
  }

  /// Active / désactive le rappel 7 jours avant (choix manuel du coach).
  void setImportantReminder(bool value) {
    _userEdited = true;
    importantReminderManuallyEdited = true;
    importantReminder = value;
    notifyListeners();
  }

  /// Met à jour la date de fin de récurrence.
  void setRecurrenceEndDate(DateTime value) {
    _userEdited = true;
    recurrenceEndDate = value;
    notifyListeners();
  }

  /// Met à jour l’équipe sélectionnée (les joueurs décochés repartent à zéro,
  /// sparrings de la nouvelle équipe décochés pour un match).
  void setTeamId(String? value) {
    _userEdited = true;
    final changed = value != teamId;
    teamId = value;
    if (changed) _resetExcludedPlayers();
    notifyListeners();
  }

  /// Match : décoche / recoche le joueur [playerId] des convoqués.
  void togglePlayerConvoked(String playerId) {
    _userEdited = true;
    if (!excludedPlayerIds.remove(playerId)) excludedPlayerIds.add(playerId);
    notifyListeners();
  }

  /// Met à jour l’index du lieu de pratique.
  void setSelectedLocationIndex(int? value) {
    _userEdited = true;
    selectedLocationIndex = value;
    notifyListeners();
  }

  /// Met à jour l’index du lieu de RDV.
  void setSelectedMeetingLocationIndex(int? value) {
    _userEdited = true;
    selectedMeetingLocationIndex = value;
    notifyListeners();
  }

  /// Libellé du lieu de RDV sélectionné, ou `null` si absent.
  String? resolveMeetingLocation(Club? club) {
    final locations = club?.practiceLocations ?? const <PracticeLocation>[];
    final index = selectedMeetingLocationIndex;
    if (index != null && index >= 0 && index < locations.length) {
      return addEventPracticeLocationLabel(locations[index]);
    }
    return null;
  }

  /// Résout le lieu de l’événement (extérieur, liste club ou saisie libre).
  String? resolveLocation(Club? club) {
    if (useAwayLocationField) {
      return addEventResolveAwayLocation(
        address: awayAddressController.text,
        city: awayCityController.text,
        postal: awayPostalController.text,
      );
    }
    final locations = club?.practiceLocations ?? const <PracticeLocation>[];
    final index = selectedLocationIndex;
    if (index != null && index >= 0 && index < locations.length) {
      return addEventPracticeLocationLabel(locations[index]);
    }
    final fallback = locationController.text.trim();
    if (fallback.isNotEmpty) return fallback;
    // Exemple du guide dans un club sans lieu enregistré : le guide ne laisse
    // toucher que « Créer », le lieu ne doit pas bloquer.
    return guideExample ? AppCopy.guide.exampleEventLocation : null;
  }

  /// Indique si tous les champs requis sont renseignés pour activer Créer.
  ///
  /// [matchPlayerIds] : joueurs de l'équipe du match (au moins un convoqué).
  bool canCreate(Club? club, {List<String> matchPlayerIds = const []}) =>
      blockingReason(club, matchPlayerIds: matchPlayerIds) == null;

  /// Première raison qui empêche d'activer Créer (affichée sous le bouton),
  /// ou `null` si le formulaire est complet. Source unique de [canCreate].
  String? blockingReason(Club? club, {List<String> matchPlayerIds = const []}) {
    if (!EventTypes.isTeamless(type) && (teamId == null || teamId!.isEmpty)) {
      return AppCopy.planning.chooseTeamSnack;
    }
    if (type == EventTypes.other && titleController.text.trim().isEmpty) {
      return AppCopy.planning.titleRequired;
    }
    if (_missingAudienceTeams) return AppCopy.planning.chooseAudienceTeams;
    if (_noPlayerConvoked(matchPlayerIds)) {
      return AppCopy.planning.keepOnePlayerConvoked;
    }
    if (isMatch && matchVenue == null) {
      return AppCopy.planning.indicateHomeOrAway;
    }

    final location = resolveLocation(club);
    if (location == null || location.isEmpty) {
      return useAwayLocationField
          ? AppCopy.planning.matchAddressRequired
          : AppCopy.planning.locationRequired;
    }

    if (!isMatch) {
      final startMin = start.hour * 60 + start.minute;
      final endMin = end.hour * 60 + end.minute;
      if (endMin <= startMin) return AppCopy.planning.endTimeAfterStart;
    }

    if (isTraining && isRecurring) {
      if (recurrenceEndDate == null) return AppCopy.planning.chooseEndDate;
      if (recurrenceEndDate!.isBefore(date)) {
        return AppCopy.planning.endDateAfterStart;
      }
    }

    final practiceLocations =
        club?.practiceLocations ?? const <PracticeLocation>[];
    if (practiceLocations.isNotEmpty && resolveMeetingLocation(club) == null) {
      return AppCopy.planning.meetingLocationRequired;
    }

    return null;
  }

  /// Message de validation à afficher, ou `null` si le formulaire est valide.
  String? validationMessage(
    Club? club, {
    List<String> matchPlayerIds = const [],
  }) {
    if (!EventTypes.isTeamless(type) && teamId == null) {
      return AppCopy.planning.chooseTeamSnack;
    }
    if (type == EventTypes.other && titleController.text.trim().isEmpty) {
      return AppCopy.planning.titleRequired;
    }
    if (_missingAudienceTeams) return AppCopy.planning.chooseAudienceTeams;
    if (_noPlayerConvoked(matchPlayerIds)) {
      return AppCopy.planning.keepOnePlayerConvoked;
    }

    if (isMatch) {
      if (matchVenue == null) {
        return AppCopy.planning.indicateHomeOrAway;
      }
      if (matchVenue == MatchVenues.away &&
          addEventResolveAwayLocation(
                address: awayAddressController.text,
                city: awayCityController.text,
                postal: awayPostalController.text,
              ) ==
              null) {
        return AppCopy.planning.matchAddressRequired;
      }
    } else {
      final startMin = start.hour * 60 + start.minute;
      final endMin = end.hour * 60 + end.minute;
      if (endMin <= startMin) {
        return AppCopy.planning.endTimeAfterStart;
      }
    }

    if (isRecurring) {
      if (recurrenceEndDate == null) {
        return AppCopy.planning.chooseEndDate;
      }
      if (recurrenceEndDate!.isBefore(date)) {
        return AppCopy.planning.endDateAfterStart;
      }
    }

    final location = resolveLocation(club);
    if (location == null || location.isEmpty) {
      return AppCopy.planning.locationRequired;
    }

    return null;
  }

  /// Valide puis crée le(s) événement(s) via [eventService].
  ///
  /// Retourne le nombre créé, ou `null` si validation / auth échoue
  /// (le message est alors dans [validationMessage] ou déjà géré).
  Future<int?> save({
    required String clubId,
    required String? creatorId,
    required Club? club,
    required List<ClubTeam> teams,
    required List<ClubMember>? members,
    required EventService eventService,
    List<String> matchPlayerIds = const [],
  }) async {
    if (creatorId == null) return null;

    final error = validationMessage(club, matchPlayerIds: matchPlayerIds);
    if (error != null) return null;

    ClubTeam? team;
    if (teamId != null) {
      for (final candidate in teams) {
        if (candidate.id == teamId) {
          team = candidate;
          break;
        }
      }
    }

    final location = resolveLocation(club)!;

    // Seuls les convoqués voient l'événement : équipe dédiée, ou (types sans
    // équipe) tout le club / les équipes choisies.
    final List<ClubTeam> audienceTeams;
    if (team != null) {
      audienceTeams = [team];
    } else if (audienceWholeClub) {
      audienceTeams = teams;
    } else {
      audienceTeams = teams
          .where((t) => audienceTeamIds.contains(t.id))
          .toList();
    }
    final wholeClub = team == null && audienceWholeClub;
    final excludedIds = isMatch && team != null
        ? excludedPlayerIds.toList()
        : <String>[];
    final audienceIds = addEventAudienceForTeams(
      audienceTeams,
      members,
      wholeClub: wholeClub,
    ).where((id) => !excludedIds.contains(id)).toList();

    saving = true;
    notifyListeners();
    try {
      return await eventService.createEvents(
        clubId: clubId,
        creatorId: creatorId,
        type: type,
        title: guideExample
            ? AppCopy.guide.exampleEventTitle
            : EventTypes.isTeamless(type)
            ? titleController.text.trim()
            : (team?.name ?? ''),
        startDate: date,
        teamIds: [for (final t in audienceTeams) t.id],
        teamMemberIds: audienceIds,
        allTeams: wholeClub,
        excludedMemberIds: excludedIds,
        location: location,
        startTime: addEventFormatTime(start),
        endTime: isMatch ? null : addEventFormatTime(end),
        meetingTime: isMatch ? addEventFormatTime(meetingTime) : null,
        meetingLocation: resolveMeetingLocation(club),
        matchVenue: isMatch ? matchVenue : null,
        recurrenceEndDate: isTraining && isRecurring ? recurrenceEndDate : null,
        importantReminder: importantReminder,
        guideExample: guideExample,
      );
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    titleController.removeListener(_onFormFieldEdited);
    locationController.removeListener(_onFormFieldEdited);
    awayCityController.removeListener(_onFormFieldEdited);
    awayPostalController.removeListener(_onFormFieldEdited);
    awayAddressController.removeListener(_onFormFieldEdited);
    locationController.dispose();
    titleController.dispose();
    awayCityController.dispose();
    awayPostalController.dispose();
    awayAddressController.dispose();
    addressService.dispose();
    super.dispose();
  }
}
