import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/services/analytics_service.dart';
import 'package:viro_team_v2/services/guide/club_guide_flow.dart';

/// Raison d'une étape du guide passée.
enum ClubGuideSkipReason {
  user('user'),
  targetMissing('target_missing'),
  notApplicable('not_applicable');

  const ClubGuideSkipReason(this.storageValue);

  /// Valeur envoyée aux analytics.
  final String storageValue;
}

/// Événements PostHog du guide de lancement du club (sans PII : le club
/// vient du groupe `club` posé par `AnalyticsService.setActiveClub`).
class ClubGuideAnalytics {
  ClubGuideAnalytics({required AnalyticsService analytics})
    : _analytics = analytics;

  final AnalyticsService _analytics;

  static const String startedEvent = 'club_guide_started';
  static const String replayedEvent = 'club_guide_replayed';
  static const String stepViewedEvent = 'club_guide_step_viewed';
  static const String stepCompletedEvent = 'club_guide_step_completed';
  static const String stepSkippedEvent = 'club_guide_step_skipped';
  static const String exitedEvent = 'club_guide_exited';
  static const String completedEvent = 'club_guide_completed';

  /// Début du guide ; [replay] ajoute `club_guide_replayed`.
  void started({required bool replay}) {
    _analytics.capture(startedEvent, {'replay': replay});
    if (replay) _analytics.capture(replayedEvent);
  }

  /// Affichage d'une étape.
  void stepViewed(ClubGuideStep step) =>
      _analytics.capture(stepViewedEvent, {'step': step.storageValue});

  /// Action réelle de l'étape constatée (ou étape explicative lue).
  void stepCompleted(ClubGuideStep step) =>
      _analytics.capture(stepCompletedEvent, {'step': step.storageValue});

  /// Étape passée, avec sa [reason].
  void stepSkipped(ClubGuideStep step, ClubGuideSkipReason reason) =>
      _analytics.capture(stepSkippedEvent, {
        'step': step.storageValue,
        'reason': reason.storageValue,
      });

  /// Guide quitté avant la fin, à l'étape [step].
  void exited(ClubGuideStep step) =>
      _analytics.capture(exitedEvent, {'step': step.storageValue});

  /// Guide terminé.
  void completed() => _analytics.capture(completedEvent);
}

final clubGuideAnalyticsProvider = Provider<ClubGuideAnalytics>(
  (ref) => ClubGuideAnalytics(analytics: ref.watch(analyticsServiceProvider)),
);
