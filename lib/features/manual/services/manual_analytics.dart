import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/services/analytics_service.dart';

/// Événements PostHog du mode d'emploi (sans PII : le texte cherché, qui peut
/// contenir un nom, n'est jamais envoyé).
class ManualAnalytics {
  ManualAnalytics({required AnalyticsService analytics})
    : _analytics = analytics;

  final AnalyticsService _analytics;

  static const String openedEvent = 'manual_opened';
  static const String entryOpenedEvent = 'manual_entry_opened';
  static const String goTappedEvent = 'manual_go_tapped';
  static const String searchEmptyEvent = 'manual_search_empty';

  /// Ouverture de la page Mode d'emploi.
  void opened() => _analytics.capture(openedEvent);

  /// Ouverture de la fiche [featureId].
  void entryOpened(String featureId) =>
      _analytics.capture(entryOpenedEvent, {'feature_id': featureId});

  /// « Y aller » touché sur la fiche [featureId].
  void goTapped(String featureId) =>
      _analytics.capture(goTappedEvent, {'feature_id': featureId});

  /// Recherche restée sans résultat.
  void searchEmpty() => _analytics.capture(searchEmptyEvent);
}

final manualAnalyticsProvider = Provider<ManualAnalytics>(
  (ref) => ManualAnalytics(analytics: ref.watch(analyticsServiceProvider)),
);
