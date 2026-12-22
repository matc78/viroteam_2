import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/features/manual/services/manual_analytics.dart';
import 'package:viro_team_v2/services/analytics_service.dart';

import '../../helpers/recording_analytics_client.dart';

void main() {
  test('noms et propriétés, sans texte cherché', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final client = RecordingAnalyticsClient();
    final service = AnalyticsService(client: client, apiKey: 'test');
    await service.start(consented: true);
    ManualAnalytics(analytics: service)
      ..opened()
      ..entryOpened('sparring')
      ..goTapped('sparring')
      ..searchEmpty();
    await Future<void>.delayed(Duration.zero);
    expect(
      [for (final c in client.captures) c.eventName],
      [
        'manual_opened',
        'manual_entry_opened',
        'manual_go_tapped',
        'manual_search_empty',
      ],
    );
    // `app_env` est ajouté à tout événement par AnalyticsService.
    expect(
      [
        for (final c in client.captures) {...?c.properties}..remove('app_env'),
      ],
      [
        <String, Object>{},
        {'feature_id': 'sparring'},
        {'feature_id': 'sparring'},
        <String, Object>{},
      ],
    );
  });
}
