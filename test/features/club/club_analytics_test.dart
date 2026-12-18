import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/features/club/services/club_analytics.dart';
import 'package:viro_team_v2/services/analytics_service.dart';

import '../../helpers/recording_analytics_client.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late RecordingAnalyticsClient client;
  late ClubAnalytics analytics;

  setUp(() {
    client = RecordingAnalyticsClient();
    analytics = ClubAnalytics(analytics: AnalyticsService(client: client));
  });

  Future<void> flushCaptures() => Future<void>.delayed(Duration.zero);

  group('ClubAnalytics', () {
    test('trackActionTapped envoie action, role et zone', () async {
      analytics.trackActionTapped(
        action: ClubAnalytics.actionPlanning,
        role: 'coach',
        zone: ClubAnalytics.zoneManagement,
      );
      await flushCaptures();

      expect(client.captures, hasLength(1));
      final capture = client.captures.single;
      expect(capture.eventName, ClubAnalytics.actionTappedEvent);
      expect(capture.properties, containsPair('action', 'planning'));
      expect(capture.properties, containsPair('role', 'coach'));
      expect(capture.properties, containsPair('zone', 'management'));
      expect(capture.properties!.containsKey('club_id'), isFalse);
      expect(
        capture.properties,
        containsPair('app_env', kReleaseMode ? 'release' : 'debug'),
      );
    });

    test('trackLockerTrophyOpened envoie la clé snake_case du trophée',
        () async {
      analytics.trackLockerTrophyOpened(
        trophyKey: ClubAnalytics.snakeId(_Key.teamWinStreak),
        scopeKind: ClubAnalytics.snakeId(_Key.club),
        role: 'player',
      );
      await flushCaptures();

      final capture = client.captures.single;
      expect(capture.eventName, ClubAnalytics.lockerTrophyOpenedEvent);
      expect(capture.properties, containsPair('trophy_key', 'team_win_streak'));
      expect(capture.properties, containsPair('scope_kind', 'club'));
    });

    test('trackLockerUsageOptIn envoie accepted et source, sans identité',
        () async {
      analytics.trackLockerUsageOptIn(
        accepted: false,
        source: ClubAnalytics.optInSourceAnalyticsConsent,
      );
      await flushCaptures();

      final capture = client.captures.single;
      expect(capture.eventName, 'locker_usage_optin');
      expect(capture.properties, containsPair('accepted', false));
      expect(capture.properties, containsPair('source', 'analytics_consent'));
      expect(capture.properties!.containsKey('club_id'), isFalse);
    });

    test('trackLockerClickerPlayed envoie score et personal_best', () async {
      analytics.trackLockerClickerPlayed(score: 57, personalBest: true);
      await flushCaptures();

      final capture = client.captures.single;
      expect(capture.eventName, 'locker_clicker_played');
      expect(capture.properties, containsPair('score', 57));
      expect(capture.properties, containsPair('personal_best', true));
      expect(capture.properties!.containsKey('member_id'), isFalse);
    });

    test('ids d’action et de zone restent stables', () {
      expect(ClubAnalytics.zoneMenu, 'menu');
      expect(ClubAnalytics.menuOpenedEvent, 'club_menu_opened');
      expect(ClubAnalytics.homeMatchTappedEvent, 'home_match_tapped');
      expect(ClubAnalytics.actionTeams, 'teams');
      expect(ClubAnalytics.actionMyFee, 'my_fee');
      expect(ClubAnalytics.actionMembers, 'members');
      expect(ClubAnalytics.zoneShortcut, 'shortcut');
      expect(ClubAnalytics.zoneFamily, 'family');
    });
  });
}

/// Enum de test pour [ClubAnalytics.snakeId].
enum _Key { teamWinStreak, club }
