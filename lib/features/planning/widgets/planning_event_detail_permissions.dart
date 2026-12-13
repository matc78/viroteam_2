import 'package:viro_team_v2/config/feature_flags.dart';
import 'package:viro_team_v2/models/club_access.dart';
import 'package:viro_team_v2/models/club_event.dart';

/// Droits et éligibilité de la feuille de détail d'événement : chaque helper
/// reprend la règle exacte de la feuille (droit planning, coach d'équipe,
/// réglages coach du club), sans état — [ClubAccess] est fourni par l'appelant.

/// Modifier / annuler l'événement : droit planning, ou coach de **toutes**
/// ses équipes avec le réglage `canCreateEvents` (jamais « tout le club »).
bool planningCanManageEvent(ClubEvent event, ClubAccess access) =>
    access.canManageEvent(event.teamIds, allTeams: event.allTeams);

/// Coach / admin : infos d'un événement non annulé modifiables.
bool planningCanEditEvent(ClubEvent event, ClubAccess access) =>
    planningCanManageEvent(event, access) && !event.canceled;

/// Convocations et notification : droit planning ou coach de toutes les
/// équipes de l'événement.
bool planningCanManageAudience(ClubEvent event, ClubAccess access) =>
    access.canManageEventAudience(event.teamIds, allTeams: event.allTeams);

/// Outils d'entraînement actifs sur cet événement (entraînement non annulé).
bool planningIsTrainingWithTools(ClubEvent event) =>
    (FeatureFlags.trainingPrepLive || FeatureFlags.trainingFeedbackLive) &&
    event.type == EventTypes.training &&
    !event.canceled;

/// Retours de séance (dormants tant que le flag est coupé).
bool planningIsFeedbackLive() => FeatureFlags.trainingFeedbackLive;

/// Coach d'une équipe de la séance : préparation et retour.
bool planningCanCoachTraining(ClubEvent event, ClubAccess access) =>
    planningIsTrainingWithTools(event) &&
    access.canCoachTraining(event.teamIds, allTeams: event.allTeams);

/// Coachs de la séance et admin : consultation des retours envoyés.
bool planningCanReviewTraining(ClubEvent event, ClubAccess access) =>
    planningIsTrainingWithTools(event) &&
    access.canReviewTraining(event.teamIds, allTeams: event.allTeams);

/// Droit planning (ou coach d'une équipe avec `canEditMemberRsvp`) :
/// éditer le RSVP d'un convoqué.
bool planningCanEditMemberRsvp(ClubEvent event, ClubAccess access) =>
    !event.canceled &&
    access.canEditMemberRsvp(event.teamIds, allTeams: event.allTeams);

/// Coach : événement d'équipe(s) à venir, convocations modifiables.
bool planningCanManageConvocations(ClubEvent event, ClubAccess access) {
  if (!planningCanManageAudience(event, access) || event.canceled) return false;
  if (event.teamIds.isEmpty || event.allTeams) return false;
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  return !event.date.isBefore(today);
}
