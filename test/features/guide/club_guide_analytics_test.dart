import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/features/guide/services/club_guide_analytics.dart';
import 'package:viro_team_v2/services/analytics_service.dart';
import 'package:viro_team_v2/services/guide/club_guide_flow.dart';

import '../../helpers/recording_analytics_client.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late RecordingAnalyticsClient client;
  late ClubGuideAnalytics analytics;

  setUp(() {
    client = RecordingAnalyticsClient();
    analytics = ClubGuideAnalytics(analytics: AnalyticsService(client: client));
  });

  Future<void> flushCaptures() => Future<void>.delayed(Duration.zero);

  List<String> names() => [for (final c in client.captures) c.eventName];
  Map<String, Object>? propsOf(String name) =>
      client.captures.firstWhere((c) => c.eventName == name).properties;

  test('started : premier passage sans rejeu', () async {
    analytics.started(replay: false);
    await flushCaptures();
    expect(names(), ['club_guide_started']);
    expect(propsOf('club_guide_started')?['replay'], false);
  });

  test('started en rejeu : started + replayed', () async {
    analytics.started(replay: true);
    await flushCaptures();
    expect(names(), ['club_guide_started', 'club_guide_replayed']);
  });

  test(
    'étapes vues, faites, passées et sortie portent la clé snake_case',
    () async {
      analytics.stepViewed(ClubGuideStep.teamCode);
      analytics.stepCompleted(ClubGuideStep.cancelEvent);
      analytics.stepSkipped(
        ClubGuideStep.federation,
        ClubGuideSkipReason.targetMissing,
      );
      analytics.exited(ClubGuideStep.event);
      analytics.completed();
      await flushCaptures();
      expect(names(), [
        'club_guide_step_viewed',
        'club_guide_step_completed',
        'club_guide_step_skipped',
        'club_guide_exited',
        'club_guide_completed',
      ]);
      expect(propsOf('club_guide_step_viewed')?['step'], 'team_code');
      expect(propsOf('club_guide_step_completed')?['step'], 'cancel_event');
      expect(propsOf('club_guide_step_skipped')?['step'], 'federation');
      expect(propsOf('club_guide_step_skipped')?['reason'], 'target_missing');
      expect(propsOf('club_guide_exited')?['step'], 'event');
    },
  );

  test('raisons de saut', () {
    expect(ClubGuideSkipReason.user.storageValue, 'user');
    expect(ClubGuideSkipReason.notApplicable.storageValue, 'not_applicable');
  });
}
