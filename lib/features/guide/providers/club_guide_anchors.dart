import 'package:viro_team_v2/services/guide/club_guide_flow.dart';

/// Identifiants des cibles du guide de lancement (`ViroGuideTarget.anchorId`).
abstract final class ClubGuideAnchors {
  static const String homeFeed = 'clubGuide.home.feed';
  static const String homeClubs = 'clubGuide.home.clubs';

  /// Puce du club du guide dans la barre des clubs (repli : toute la barre).
  static const String homeClub = 'clubGuide.home.club';
  static const String teamCreate = 'clubGuide.team.create';
  static const String teamInvite = 'clubGuide.team.invite';
  static const String teamCode = 'clubGuide.team.code';
  static const String planningAdd = 'clubGuide.planning.add';
  static const String eventSave = 'clubGuide.event.save';
  static const String eventCancel = 'clubGuide.event.cancel';
  static const String eventDelete = 'clubGuide.event.delete';
  static const String federationLink = 'clubGuide.team.federation';

  /// Champ du lien de poule, dans la feuille ouverte depuis [federationLink].
  static const String federationUrl = 'clubGuide.team.federation.url';

  // Passages : boutons qui mènent, page par page, à la cible d'une étape.
  static const String clubMenuButton = 'clubGuide.club.menu';
  static const String clubMenuTeams = 'clubGuide.club.menu.teams';
  static const String clubMenuPlanning = 'clubGuide.club.menu.planning';
  static const String teamsManageTab = 'clubGuide.teams.manageTab';
  static const String planningExampleEvent = 'clubGuide.planning.example';

  static const List<String> _towardTeams = [
    teamsManageTab,
    clubMenuTeams,
    clubMenuButton,
    homeClub,
  ];
  static const List<String> _towardPlanning = [
    clubMenuPlanning,
    clubMenuButton,
    homeClub,
  ];

  /// Passages vers la cible de [step], du plus proche (même page) au plus
  /// lointain (accueil) : le premier affiché est montré à l'admin.
  static List<String> waypointsFor(ClubGuideStep step) => switch (step) {
    ClubGuideStep.team ||
    ClubGuideStep.teamCode ||
    ClubGuideStep.federation => _towardTeams,
    ClubGuideStep.event => _towardPlanning,
    // L'exemple (annulé ou non) reste au planning ; si un autre jour est
    // affiché, le repli ouvre le planning sur son jour (pas de détour par
    // le menu, qui ramènerait au planning du jour : boucle).
    ClubGuideStep.cancelEvent ||
    ClubGuideStep.deleteEvent => const [planningExampleEvent],
    ClubGuideStep.home || ClubGuideStep.done => const [],
  };

  /// Sous-bulles de l'étape accueil, dans l'ordre.
  static const List<String> homeAnchors = [homeFeed, homeClubs];

  /// Cibles d'une étape, par priorité : la première affichée sur l'écran
  /// courant l'emporte (ex. bouton Enregistrer avant le « + » du planning).
  static List<String> forStep(
    ClubGuideStep step, {
    int homeIndex = 0,
    bool actionDone = false,
  }) => switch (step) {
    ClubGuideStep.home =>
      homeAnchors[homeIndex] == homeClubs
          ? const [homeClub, homeClubs]
          : [homeAnchors[homeIndex]],
    ClubGuideStep.team => const [teamCreate],
    ClubGuideStep.teamCode =>
      actionDone ? const [teamCode] : const [teamInvite],
    ClubGuideStep.event => const [eventSave, planningAdd],
    ClubGuideStep.cancelEvent => const [eventCancel],
    ClubGuideStep.deleteEvent => const [eventDelete],
    ClubGuideStep.federation => const [federationUrl, federationLink],
    ClubGuideStep.done => const [],
  };
}
