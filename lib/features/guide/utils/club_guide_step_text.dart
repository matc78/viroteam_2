import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/guide/providers/club_guide_controller.dart';

/// Titre et texte de la bulle pour l'étape courante de [session] ;
/// [anchorId] : cible montrée (le formulaire d'événement a son
/// propre texte).
({String title, String body}) clubGuideStepText(
  ClubGuideSession session, {
  String? anchorId,
}) {
  final copy = AppCopy.guide;
  if (anchorId == ClubGuideAnchors.eventSave) {
    return (title: copy.eventSaveTitle, body: copy.eventSaveBody);
  }
  return switch (session.step) {
    ClubGuideStep.home => (title: copy.homeFeedTitle, body: copy.homeFeedBody),
    ClubGuideStep.team =>
      session.teamExplanatory
          ? (title: copy.teamReplayTitle, body: copy.teamReplayBody)
          : (title: copy.teamTitle, body: copy.teamBody),
    ClubGuideStep.teamCode =>
      session.actionDone
          ? (title: copy.teamCodeDoneTitle, body: copy.teamCodeDoneBody)
          : (title: copy.teamCodeTitle, body: copy.teamCodeBody),
    ClubGuideStep.event => (title: copy.eventTitle, body: copy.eventBody),
    ClubGuideStep.cancelEvent =>
      session.detailSeen
          ? (title: copy.cancelEventTitle, body: copy.cancelEventBody)
          : (title: copy.eventInfoTitle, body: copy.eventInfoBody),
    ClubGuideStep.deleteEvent => (
      title: copy.deleteEventTitle,
      body: copy.deleteEventBody,
    ),
    ClubGuideStep.federation =>
      session.federationExplanatory
          ? (title: copy.federationTitle, body: copy.federationAlreadyLinked)
          : (title: copy.federationTitle, body: copy.federationBody),
    ClubGuideStep.done =>
      session.teamId == null
          ? (title: copy.doneNoTeamTitle, body: copy.doneNoTeamBody)
          : (title: copy.doneTitle, body: copy.doneBody),
  };
}

/// Titre et texte de la bulle d'un passage ([ClubGuideAnchors.waypointsFor])
/// pendant [step].
({String title, String body}) clubGuideWaypointText(
  String anchorId, {
  required ClubGuideStep step,
}) {
  final copy = AppCopy.guide;
  if (anchorId == ClubGuideAnchors.planningExampleEvent &&
      step == ClubGuideStep.deleteEvent) {
    return (title: copy.waypointCanceledTitle, body: copy.waypointCanceledBody);
  }
  if (anchorId == ClubGuideAnchors.clubMenuButton &&
      step == ClubGuideStep.event) {
    return (
      title: copy.waypointMenuPlanningTitle,
      body: copy.waypointMenuPlanningBody,
    );
  }
  return switch (anchorId) {
    ClubGuideAnchors.clubMenuButton => (
      title: copy.waypointMenuTitle,
      body: copy.waypointMenuBody,
    ),
    ClubGuideAnchors.clubMenuTeams => (
      title: copy.waypointTeamsTitle,
      body: copy.waypointTeamsBody,
    ),
    ClubGuideAnchors.clubMenuPlanning => (
      title: copy.waypointPlanningTitle,
      body: copy.waypointPlanningBody,
    ),
    ClubGuideAnchors.teamsManageTab => (
      title: copy.waypointManageTabTitle,
      body: copy.waypointManageTabBody,
    ),
    ClubGuideAnchors.planningExampleEvent => (
      title: copy.waypointExampleTitle,
      body: copy.waypointExampleBody,
    ),
    _ => (title: copy.waypointClubTitle, body: copy.waypointClubBody),
  };
}
