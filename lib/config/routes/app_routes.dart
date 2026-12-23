import 'package:viro_team_v2/features/training/providers/training_providers.dart';

/// Chemins de routes et constructeurs de chemins typés, par domaine.
/// (Découpé depuis `lib/config/routes.dart` : ce fichier reste le point
/// d'entrée unique, voir le barrel `lib/config/routes.dart`.)
abstract final class AppRoutes {

  static const entry = '/';

  static const loading = '/loading';

  /// Session Auth ouverte, Firestore ou App Check a refusé le démarrage.
  static const startupBlocked = '/startup-blocked';

  static const updateRequired = '/update-required';

  static const login = '/login';

  static const signup = '/signup';

  static const join = '/join';

  static const joinPreview = '/join/preview';

  static const clubSetup = '/club-setup';

  static const home = '/home';

  static const memberPlanning = '/planning';

  static const profile = '/profile';

  static const userSettings = '/settings';

  static const settingsAccount = '/settings/account';

  static const settingsDeleteAccount = '/settings/account/delete';

  static const settingsNotifications = '/settings/notifications';

  static const settingsAppearance = '/settings/appearance';

  static const settingsPrivacy = '/settings/privacy';

  static const clubs = '/clubs';

  static const clubDetail = '/club/:clubId';

  static const clubMembers = '/club/:clubId/members';

  static const clubMyTeams = '/club/:clubId/teams';

  static const clubManageTeams = '/club/:clubId/teams/manage';

  /// Classement de la poule fédérale d'une équipe (joueurs, coachs, parents).
  static const clubTeamStandings = '/club/:clubId/teams/:teamId/standings';

  /// Saison d'une équipe de la poule (parcours, stats, salles).
  static const clubTeamStandingsSeason =
      '/club/:clubId/teams/:teamId/standings/:poolTeamKey';

  static const clubPlanning = '/club/:clubId/planning';

  /// Vestiaire complet du club (trophées, classements) ; `?scope=` choisit
  /// la puce ouverte.
  static const clubLocker = '/club/:clubId/locker';

  /// Page Feedback, tous clubs : « Gestion » et « Pour moi » ;
  /// `?tab=manage|mine` choisit la partie ouverte.
  static const trainingFeedbackHub = '/feedback';

  /// Page Feedback ouverte sur [tab] (partie par défaut si `null`).
  static String trainingFeedbackHubPath({TrainingFeedbackHubTab? tab}) => Uri(
    path: trainingFeedbackHub,
    queryParameters: tab == null ? null : {'tab': tab.name},
  ).toString();

  /// Feedback entraînement : entraînements passés de mes équipes.
  static const clubTrainingFeedbackList = '/club/:clubId/training/feedback';

  /// Retour de séance d'un coach (saisie).
  static const clubTrainingFeedback = '/club/:clubId/events/:eventId/feedback';

  /// Retours envoyés sur une séance (lecture seule, coachs et admin) ;
  /// `?coach=` limite à un coach.
  static const clubTrainingFeedbackReview =
      '/club/:clubId/events/:eventId/feedback/review';

  /// Retour du coach reçu par un joueur (ou son parent) ; `?member=` : fiche
  /// destinataire (soi ou enfant).
  static const clubTrainingFeedbackReceived =
      '/club/:clubId/events/:eventId/feedback/received';

  /// Préparation d'un entraînement (une partie par coach).
  static const clubTrainingPrep = '/club/:clubId/events/:eventId/prep';

  /// Compo de match (titulaires volley) pour une équipe.
  static const clubMatchLineup = '/club/:clubId/events/:eventId/lineup';

  /// Bibliothèque des séances passées, ouverte depuis une préparation.
  static const clubTrainingLibrary =
      '/club/:clubId/events/:eventId/prep/library';

  /// Exercice de la préparation d'un coach.
  static const clubTrainingDrill =
      '/club/:clubId/events/:eventId/prep/:coachUid/drill/:drillId';

  /// Tableau blanc d'un exercice (index dans `boards`).
  static const clubTrainingBoard =
      '/club/:clubId/events/:eventId/prep/:coachUid/drill/:drillId/board/:boardIndex';

  static const clubAddEvent = '/club/:clubId/planning/add';

  static const clubAnnouncements = '/club/:clubId/announcements';

  static const clubFees = '/club/:clubId/fees';

  static const clubMyFee = '/club/:clubId/fees/mine';

  static const clubFeePay = '/club/:clubId/fees/pay';

  static const clubCalendarSync = '/club/:clubId/calendar-sync';

  static const clubAppearance = '/club/:clubId/appearance';

  static const clubEquipment = '/club/:clubId/equipment';

  static const clubActivity = '/club/:clubId/activity';

  /// Présences du club (staff : tout le club ; coach : ses équipes).
  static const clubAttendance = '/club/:clubId/attendance';

  /// Présences d'une équipe (`?period=` : nom d'[AttendancePeriod]).
  static const clubAttendanceTeam = '/club/:clubId/attendance/:teamId';

  static const clubSettings = '/club/:clubId/settings';

  static const clubLocations = '/club/:clubId/locations';

  /// Mode d'emploi (admins et coachs), tous clubs : page, rubrique et fiche.
  static const manual = '/manual';

  static const manualCategory = '/manual/category/:categoryId';

  static const manualEntry = '/manual/entry/:entryId';

  /// Nouveautés version par version ; `?version=` ouvre sur une version.
  static const manualReleases = '/manual/releases';

  static const conversations = '/conversations';

  static const conversation = '/conversations/:clubId/:conversationId';

  static const designPreview = '/dev/design';

  static String clubDetailPath(String clubId) => '/club/$clubId';

  static String clubMembersPath(String clubId) => '/club/$clubId/members';

  /// Vestiaire du club, ouvert sur la puce [scopeId] si fournie.
  static String clubLockerPath(String clubId, {String? scopeId}) => Uri(
    path: '/club/$clubId/locker',
    queryParameters: scopeId == null || scopeId.isEmpty
        ? null
        : {'scope': scopeId},
  ).toString();

  static String clubMyTeamsPath(String clubId, {String? tab}) {
    final base = '/club/$clubId/teams';
    if (tab == null || tab.isEmpty) return base;
    return '$base?tab=$tab';
  }

  static String clubManageTeamsPath(String clubId) =>
      clubMyTeamsPath(clubId, tab: 'manage');

  static String clubTeamStandingsPath(String clubId, String teamId) =>
      '/club/$clubId/teams/$teamId/standings';

  static String clubTeamStandingsSeasonPath(
    String clubId,
    String teamId,
    String poolTeamKey,
  ) => '/club/$clubId/teams/$teamId/standings/${Uri.encodeComponent(poolTeamKey)}';

  /// Planning du club, ouvert sur [date] (`YYYY-MM-DD`) avec l’event
  /// [eventId] mis en avant (deep link de notif).
  static String clubPlanningPath(
    String clubId, {
    String? date,
    String? eventId,
  }) {
    final base = '/club/$clubId/planning';
    final query = <String, String>{
      if (date != null && date.isNotEmpty) 'date': date,
      if (eventId != null && eventId.isNotEmpty) 'eventId': eventId,
    };
    if (query.isEmpty) return base;
    return Uri(path: base, queryParameters: query).toString();
  }

  static String clubTrainingFeedbackListPath(String clubId) =>
      '/club/$clubId/training/feedback';

  static String clubTrainingFeedbackPath(String clubId, String eventId) =>
      '/club/$clubId/events/$eventId/feedback';

  static String clubTrainingFeedbackReviewPath(
    String clubId,
    String eventId, {
    String? coachUid,
  }) => Uri(
    path: '/club/$clubId/events/$eventId/feedback/review',
    queryParameters: coachUid == null ? null : {'coach': coachUid},
  ).toString();

  static String clubTrainingFeedbackReceivedPath(
    String clubId,
    String eventId, {
    required String memberId,
  }) => Uri(
    path: '/club/$clubId/events/$eventId/feedback/received',
    queryParameters: {'member': memberId},
  ).toString();

  static String clubTrainingPrepPath(String clubId, String eventId) =>
      '/club/$clubId/events/$eventId/prep';

  /// Chemin de la compo de match pour [clubId] / [eventId].
  static String clubMatchLineupPath(String clubId, String eventId) =>
      '/club/$clubId/events/$eventId/lineup';

  static String clubTrainingLibraryPath(String clubId, String eventId) =>
      '/club/$clubId/events/$eventId/prep/library';

  static String clubTrainingDrillPath(
    String clubId,
    String eventId,
    String coachUid,
    String drillId,
  ) => '/club/$clubId/events/$eventId/prep/$coachUid/drill/$drillId';

  static String clubTrainingBoardPath(
    String clubId,
    String eventId,
    String coachUid,
    String drillId,
    int boardIndex,
  ) =>
      '/club/$clubId/events/$eventId/prep/$coachUid/drill/$drillId/board/$boardIndex';

  static String clubAnnouncementsPath(String clubId) =>
      '/club/$clubId/announcements';

  static String clubFeesPath(String clubId) => '/club/$clubId/fees';

  static String clubMyFeePath(String clubId) => '/club/$clubId/fees/mine';

  static String clubCalendarSyncPath(String clubId, {String? eventId}) {
    final base = '/club/$clubId/calendar-sync';
    if (eventId == null || eventId.isEmpty) return base;
    return '$base?eventId=$eventId';
  }

  static String clubAddEventPath(String clubId, {String? date}) {
    final base = '/club/$clubId/planning/add';
    if (date == null || date.isEmpty) return base;
    return '$base?date=$date';
  }

  static String clubAppearancePath(String clubId) => '/club/$clubId/appearance';

  static String clubEquipmentPath(String clubId) => '/club/$clubId/equipment';

  static String clubActivityPath(String clubId) => '/club/$clubId/activity';

  static String clubAttendancePath(String clubId) =>
      '/club/$clubId/attendance';

  static String clubAttendanceTeamPath(
    String clubId,
    String teamId, {
    String? period,
  }) => Uri(
    path: '/club/$clubId/attendance/$teamId',
    queryParameters: period == null ? null : {'period': period},
  ).toString();

  static String clubSettingsPath(String clubId) => '/club/$clubId/settings';

  static String clubLocationsPath(String clubId) => '/club/$clubId/locations';

  static String manualCategoryPath(String categoryId) =>
      '/manual/category/$categoryId';

  static String manualEntryPath(String entryId) => '/manual/entry/$entryId';

  static String manualReleasesPath(String version) =>
      '$manualReleases?version=$version';

  static String conversationPath(String clubId, String conversationId) =>
      '/conversations/$clubId/$conversationId';

  /// Écran de mise à jour obligatoire, en mémorisant la route demandée
  /// [from] (`?from=`) pour y revenir si l'exigence est levée.
  static String updateRequiredPath({required Uri from}) {
    if (from.path == loading) return updateRequired;
    return Uri(
      path: updateRequired,
      queryParameters: {'from': from.toString()},
    ).toString();
  }

  /// Destination une fois l'exigence levée : la route mémorisée par
  /// [updateRequiredPath] si elle est interne, sinon le chargement.
  static String afterUpdateRequired(Uri location) {
    final from = location.queryParameters['from'];
    final isInternal =
        from != null && from.startsWith('/') && !from.startsWith('//');
    return isInternal ? from : loading;
  }
}
