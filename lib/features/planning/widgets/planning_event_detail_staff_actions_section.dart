import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/config/feature_flags.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/providers/club_access_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_detail_providers.dart';
import 'package:viro_team_v2/features/planning/widgets/planning_event_detail_action_button.dart';
import 'package:viro_team_v2/features/planning/widgets/planning_event_detail_permissions.dart';
import 'package:viro_team_v2/features/training/providers/training_providers.dart';
import 'package:viro_team_v2/models/club_access.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/services/event/event_date_helpers.dart';
import 'package:viro_team_v2/services/lineup/lineup_formations.dart';

/// Grille 2 colonnes des actions staff du détail d'événement : à gauche
/// Modifier / Convoqués, à droite Notifier / Compos / prépa / retours.
/// Chaque action n'apparaît que si l'événement et les droits l'autorisent.
class PlanningEventDetailStaffActionsSection extends ConsumerWidget {
  const PlanningEventDetailStaffActionsSection({
    super.key,
    required this.clubId,
    required this.event,
    required this.sendingPush,
    this.rsvpMemberId,
    required this.onEditEvent,
    required this.onConvocations,
    required this.onSendPush,
    required this.onOpenTraining,
  });

  final String clubId;
  final ClubEvent event;

  /// Notification push en cours (action « Notifier » occupée).
  final bool sendingPush;

  /// Convoqué visé par la feuille (soi ou enfant) : pour le retour reçu.
  final String? rsvpMemberId;

  final VoidCallback onEditEvent;
  final VoidCallback onConvocations;
  final VoidCallback onSendPush;

  /// Ouvre [location] (écran d'entraînement) ; la feuille se ferme avant.
  final void Function(String location) onOpenTraining;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(clubAccessProvider(clubId));
    final left = _staffActionsLeft(access);
    final right = _staffActionsRight(ref, access, rsvpMemberId: rsvpMemberId);
    return _buildActionsGrid(left, right);
  }

  /// Colonne gauche : Modifier / Convoqués.
  List<PlanningEventDetailAction> _staffActionsLeft(ClubAccess access) {
    return [
      if (planningCanEditEvent(event, access))
        PlanningEventDetailAction(
          icon: ViroIcons.edit,
          label: AppCopy.planning.editEventActionShort,
          onPressed: onEditEvent,
        ),
      if (planningCanManageConvocations(event, access))
        PlanningEventDetailAction(
          icon: ViroIcons.users,
          label: AppCopy.planning.manageConvocationsShort,
          onPressed: onConvocations,
        ),
    ];
  }

  /// Colonne droite : Notifier / Compos / prépa / retours. [rsvpMemberId]
  /// pour le retour reçu (soi ou enfant).
  List<PlanningEventDetailAction> _staffActionsRight(
    WidgetRef ref,
    ClubAccess access, {
    String? rsvpMemberId,
  }) {
    final actions = <PlanningEventDetailAction>[];

    if (planningCanManageAudience(event, access)) {
      actions.add(
        PlanningEventDetailAction(
          icon: ViroIcons.bell,
          label: sendingPush
              ? AppCopy.planning.sending
              : AppCopy.planning.sendNotificationShort,
          onPressed: sendingPush ? null : onSendPush,
          primary: true,
          busy: sendingPush,
        ),
      );
    }

    // Coach d'équipe sur un match non annulé (une seule équipe) d'un club de
    // sport collectif dont l'app sait dessiner la compo.
    if (FeatureFlags.matchLineupLive &&
        event.type == EventTypes.match &&
        !event.canceled &&
        !event.allTeams &&
        event.teamIds.length == 1) {
      final club = ref.watch(clubProvider(clubId)).value;
      if (club != null &&
          lineupSportFor(club.sport) != null &&
          access.coachesTeam(event.teamIds.single)) {
        actions.add(
          PlanningEventDetailAction(
            icon: ViroIcons.matchLineup,
            label: AppCopy.lineup.actionShort,
            onPressed: () =>
                onOpenTraining(AppRoutes.clubMatchLineupPath(clubId, event.id)),
          ),
        );
      }
    }

    if (!planningIsTrainingWithTools(event)) return actions;

    final uid = ref.watch(trainingAuthUidProvider);
    final started = _isDayOrPast(event);
    // Le jour J : préparation et retour tous deux possibles.
    final preparable =
        !started ||
        EventDateHelpers.sameCalendarDay(event.date, DateTime.now());
    final anyFeedbackSent = event.trainingFeedbackSentBy.isNotEmpty;

    if (FeatureFlags.trainingPrepLive &&
        planningCanCoachTraining(event, access) &&
        preparable) {
      final plans =
          ref
              .watch(
                trainingPlansProvider((
                  clubId: clubId,
                  eventId: event.id,
                )),
              )
              .value ??
          const [];
      final hasPlan = plans.any((plan) => plan.coachUid == uid);
      actions.add(
        PlanningEventDetailAction(
          icon: ViroIcons.trainingPrep,
          label: hasPlan
              ? AppCopy.training.myPrepAction
              : AppCopy.training.prepareActionShort,
          onPressed: () => onOpenTraining(
            AppRoutes.clubTrainingPrepPath(clubId, event.id),
          ),
        ),
      );
    }
    if (planningIsFeedbackLive() &&
        planningCanCoachTraining(event, access) &&
        started) {
      final sent = uid != null && event.trainingFeedbackSentByCoach(uid);
      actions.add(
        PlanningEventDetailAction(
          icon: sent ? ViroIcons.checkCircle : ViroIcons.feedback,
          label: sent
              ? AppCopy.training.feedbackSentAction
              : AppCopy.training.feedbackAction,
          onPressed: () => onOpenTraining(
            AppRoutes.clubTrainingFeedbackPath(clubId, event.id),
          ),
        ),
      );
    }
    if (planningIsFeedbackLive() &&
        planningCanReviewTraining(event, access) &&
        started &&
        anyFeedbackSent) {
      actions.add(
        PlanningEventDetailAction(
          icon: ViroIcons.eye,
          label: AppCopy.training.reviewAction,
          onPressed: () => onOpenTraining(
            AppRoutes.clubTrainingFeedbackReviewPath(clubId, event.id),
          ),
        ),
      );
    }
    if (planningIsFeedbackLive() &&
        !planningCanCoachTraining(event, access) &&
        started &&
        anyFeedbackSent &&
        rsvpMemberId != null &&
        event.isInvitedAsPlayer(rsvpMemberId)) {
      actions.add(
        PlanningEventDetailAction(
          icon: ViroIcons.feedback,
          label: AppCopy.training.reviewReceivedAction,
          onPressed: () => onOpenTraining(
            AppRoutes.clubTrainingFeedbackReceivedPath(
              clubId,
              event.id,
              memberId: rsvpMemberId,
            ),
          ),
        ),
      );
    }

    return actions;
  }

  /// Événement du jour ou passé (retour de séance possible).
  bool _isDayOrPast(ClubEvent event) {
    if (event.canceled) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final eventDay = DateTime(
      event.date.year,
      event.date.month,
      event.date.day,
    );
    return !eventDay.isAfter(today);
  }

  /// Grille 2 colonnes : gauche Modifier / Convoqués, droite Notifier / Compos.
  Widget _buildActionsGrid(
    List<PlanningEventDetailAction> left,
    List<PlanningEventDetailAction> right,
  ) {
    if (left.isEmpty && right.isEmpty) return const SizedBox.shrink();

    final Widget body;
    if (left.isEmpty) {
      body = PlanningEventDetailActionColumn(actions: right);
    } else if (right.isEmpty) {
      body = PlanningEventDetailActionColumn(actions: left);
    } else {
      body = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: PlanningEventDetailActionColumn(actions: left)),
          const SizedBox(width: ViroSpacing.sm),
          Expanded(child: PlanningEventDetailActionColumn(actions: right)),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: ViroSpacing.sm),
      child: body,
    );
  }
}
