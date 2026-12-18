import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/providers/usage_race_sync_provider.dart';
import 'package:viro_team_v2/services/analytics_consent_service.dart';

void main() {
  group('usageRaceTarget', () {
    bool? target(
      AnalyticsConsent consent, {
      bool optedIn = false,
      bool? under15 = false,
    }) => usageRaceTarget(
      consent: consent,
      optedIn: optedIn,
      under15: under15,
    );

    test('mesure acceptée : entre dans la course (sans redemander)', () {
      expect(target(AnalyticsConsent.granted), isTrue);
      expect(target(AnalyticsConsent.granted, optedIn: true), isNull);
    });

    test('moins de 15 ans ou âge inconnu : jamais inscrit', () {
      expect(target(AnalyticsConsent.granted, under15: true), isNull);
      expect(target(AnalyticsConsent.granted, under15: null), isNull);
    });

    test('mesure refusée : sort de la course', () {
      expect(target(AnalyticsConsent.denied, optedIn: true), isFalse);
      expect(target(AnalyticsConsent.denied), isNull);
    });

    test('jamais répondue : on ne touche à rien', () {
      expect(target(AnalyticsConsent.unknown), isNull);
      expect(target(AnalyticsConsent.unknown, optedIn: true), isNull);
    });
  });
}
