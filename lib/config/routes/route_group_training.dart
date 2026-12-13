import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:viro_team_v2/config/feature_flags.dart';
import 'package:viro_team_v2/config/routes/app_routes.dart';
import 'package:viro_team_v2/features/training/providers/training_providers.dart';
import 'package:viro_team_v2/features/training/screens/training_board_screen.dart';
import 'package:viro_team_v2/features/training/screens/training_drill_editor_screen.dart';
import 'package:viro_team_v2/features/training/screens/training_feedback_hub_screen.dart';
import 'package:viro_team_v2/features/training/screens/training_feedback_list_screen.dart';
import 'package:viro_team_v2/features/training/screens/training_feedback_received_screen.dart';
import 'package:viro_team_v2/features/training/screens/training_feedback_review_screen.dart';
import 'package:viro_team_v2/features/training/screens/training_feedback_screen.dart';
import 'package:viro_team_v2/features/training/screens/training_library_screen.dart';
import 'package:viro_team_v2/features/training/screens/training_prep_screen.dart';

/// Redirige vers l'accueil les routes des retours de séance tant qu'ils sont
/// dormants ([FeatureFlags.trainingFeedbackLive]) ; `null` sinon.
String? _trainingFeedbackRedirect(BuildContext context, GoRouterState state) =>
    FeatureFlags.trainingFeedbackLive ? null : AppRoutes.home;

/// Routes du domaine entraînement : page Feedback (tous clubs), retours de
/// séance (saisie, revue, reçus) et préparation (séance, bibliothèque,
/// exercice, tableau blanc).
List<GoRoute> trainingRoutes() {
  return [
    // Retours de séance dormants : toutes leurs routes renvoient à
    // l'accueil tant que `FeatureFlags.trainingFeedbackLive` est coupé.
    GoRoute(
      path: AppRoutes.trainingFeedbackHub,
      redirect: _trainingFeedbackRedirect,
      builder: (_, state) => TrainingFeedbackHubScreen(
        initialTab: TrainingFeedbackHubTab.values
            .where((tab) => tab.name == state.uri.queryParameters['tab'])
            .firstOrNull,
      ),
    ),
    GoRoute(
      path: AppRoutes.clubTrainingFeedbackList,
      redirect: _trainingFeedbackRedirect,
      builder: (_, state) =>
          TrainingFeedbackListScreen(clubId: state.pathParameters['clubId']!),
    ),
    GoRoute(
      path: AppRoutes.clubTrainingFeedback,
      redirect: _trainingFeedbackRedirect,
      builder: (_, state) => TrainingFeedbackScreen(
        clubId: state.pathParameters['clubId']!,
        eventId: state.pathParameters['eventId']!,
      ),
    ),
    GoRoute(
      path: AppRoutes.clubTrainingFeedbackReview,
      redirect: _trainingFeedbackRedirect,
      builder: (_, state) => TrainingFeedbackReviewScreen(
        clubId: state.pathParameters['clubId']!,
        eventId: state.pathParameters['eventId']!,
        coachUid: state.uri.queryParameters['coach'],
      ),
    ),
    GoRoute(
      path: AppRoutes.clubTrainingFeedbackReceived,
      // Lien sans fiche destinataire : la liste des retours reçus.
      redirect: (context, state) =>
          _trainingFeedbackRedirect(context, state) ??
          (state.uri.queryParameters['member'] == null
              ? AppRoutes.trainingFeedbackHubPath(
                  tab: TrainingFeedbackHubTab.mine,
                )
              : null),
      builder: (_, state) => TrainingFeedbackReceivedScreen(
        clubId: state.pathParameters['clubId']!,
        eventId: state.pathParameters['eventId']!,
        memberId: state.uri.queryParameters['member']!,
      ),
    ),
    GoRoute(
      path: AppRoutes.clubTrainingPrep,
      builder: (_, state) => TrainingPrepScreen(
        clubId: state.pathParameters['clubId']!,
        eventId: state.pathParameters['eventId']!,
      ),
    ),
    GoRoute(
      path: AppRoutes.clubTrainingLibrary,
      builder: (_, state) => TrainingLibraryScreen(
        clubId: state.pathParameters['clubId']!,
        eventId: state.pathParameters['eventId']!,
      ),
    ),
    GoRoute(
      path: AppRoutes.clubTrainingDrill,
      builder: (_, state) => TrainingDrillEditorScreen(
        clubId: state.pathParameters['clubId']!,
        eventId: state.pathParameters['eventId']!,
        coachUid: state.pathParameters['coachUid']!,
        drillId: state.pathParameters['drillId']!,
      ),
    ),
    GoRoute(
      path: AppRoutes.clubTrainingBoard,
      builder: (_, state) => TrainingBoardScreen(
        clubId: state.pathParameters['clubId']!,
        eventId: state.pathParameters['eventId']!,
        coachUid: state.pathParameters['coachUid']!,
        drillId: state.pathParameters['drillId']!,
        boardIndex:
            int.tryParse(state.pathParameters['boardIndex'] ?? '') ?? 0,
      ),
    ),
  ];
}
