import 'package:viro_team_v2/models/club_guide_progress.dart';

/// Étapes du guide de lancement du club (ordre d'affichage).
enum ClubGuideStep {
  home('home'),
  team('team'),
  teamCode('team_code'),
  event('event'),
  cancelEvent('cancel_event'),
  deleteEvent('delete_event'),
  federation('federation'),
  done('done');

  const ClubGuideStep(this.storageValue);

  /// Valeur stockée et envoyée aux analytics (snake_case).
  final String storageValue;

  /// Étape depuis sa valeur stockée ; inconnue → [home].
  static ClubGuideStep fromStorage(Object? value) => ClubGuideStep.values
      .firstWhere((s) => s.storageValue == value, orElse: () => home);
}

/// Étapes du guide pour un club : la liaison fédé seulement si le sport du
/// club a une fédération synchronisable ([federationAvailable]).
List<ClubGuideStep> clubGuideSteps({required bool federationAvailable}) => [
  ClubGuideStep.home,
  ClubGuideStep.team,
  ClubGuideStep.teamCode,
  // Même page que le code d'équipe : avant le détour par le planning.
  if (federationAvailable) ClubGuideStep.federation,
  ClubGuideStep.event,
  ClubGuideStep.cancelEvent,
  ClubGuideStep.deleteEvent,
  ClubGuideStep.done,
];

/// Étape suivant [current] dans [steps], `null` après la dernière.
ClubGuideStep? nextClubGuideStep(
  ClubGuideStep current,
  List<ClubGuideStep> steps,
) {
  final index = steps.indexOf(current);
  if (index < 0 || index + 1 >= steps.length) return null;
  return steps[index + 1];
}

/// `true` si [step] agit sur une équipe : sans équipe, elle n'a rien à montrer.
bool clubGuideStepNeedsTeam(ClubGuideStep step) => switch (step) {
  ClubGuideStep.teamCode ||
  ClubGuideStep.federation ||
  ClubGuideStep.event => true,
  _ => false,
};

/// L'étape fédé ne fait que montrer l'emplacement si l'équipe est déjà liée.
bool isFederationStepExplanatory({required bool teamAlreadyLinked}) =>
    teamAlreadyLinked;

/// Au rejeu, l'étape équipe fait choisir une équipe existante.
bool isTeamStepAChoice({required int existingTeamCount}) =>
    existingTeamCount > 0;

/// Club à qui proposer le guide : premier de [clubIds] où l'utilisateur est
/// admin, dont les équipes sont chargées et vides, sans état de guide.
String? pickClubGuideOffer({
  required List<String> clubIds,
  required bool Function(String clubId) isAdmin,
  required Map<String, int> teamCountByClub,
  required Map<String, ClubGuideProgress> guides,
}) {
  for (final clubId in clubIds) {
    if (!isAdmin(clubId)) continue;
    if (teamCountByClub[clubId] != 0) continue;
    if (guides.containsKey(clubId)) continue;
    return clubId;
  }
  return null;
}

/// Club à qui rappeler le guide : premier club admin dont le guide a été
/// remis à plus tard ou quitté en cours de route.
String? pickClubGuideReminder({
  required List<String> clubIds,
  required bool Function(String clubId) isAdmin,
  required Map<String, ClubGuideProgress> guides,
}) {
  for (final clubId in clubIds) {
    if (!isAdmin(clubId)) continue;
    final status = guides[clubId]?.status;
    if (status == ClubGuideStatus.skipped ||
        status == ClubGuideStatus.inProgress) {
      return clubId;
    }
  }
  return null;
}
