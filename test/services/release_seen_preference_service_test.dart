import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:viro_team_v2/services/release_seen_preference_service.dart';

void main() {
  test('rien vu, puis version vue retrouvée au lancement suivant', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final service = ReleaseSeenPreferenceService(preferences: preferences);
    expect(service.readSync(), isNull);
    await service.write('2.6.1');
    expect(
      ReleaseSeenPreferenceService(preferences: preferences).readSync(),
      '2.6.1',
    );
  });
}
