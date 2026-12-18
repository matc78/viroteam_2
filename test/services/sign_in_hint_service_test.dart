import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:viro_team_v2/models/sign_in_hint.dart';
import 'package:viro_team_v2/services/sign_in_hint_service.dart';

void main() {
  const hint = SignInHint(method: SignInMethod.google, email: 'a@b.fr');

  group('SignInHintService', () {
    test('renvoie null sans souvenir enregistré', () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();

      expect(SignInHintService(preferences: preferences).readSync(), isNull);
    });

    test('write puis readSync restituent le souvenir', () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final service = SignInHintService(preferences: preferences);

      await service.write(hint);

      expect(service.readSync(), hint);
      expect(SignInHintService(preferences: preferences).readSync(), hint);
    });

    test('une valeur stockée illisible renvoie null', () async {
      SharedPreferences.setMockInitialValues({
        'last_sign_in_hint_v1': '{pas du json',
      });
      final preferences = await SharedPreferences.getInstance();

      expect(SignInHintService(preferences: preferences).readSync(), isNull);
    });

    test('clear efface le souvenir', () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final service = SignInHintService(preferences: preferences);
      await service.write(hint);

      await service.clear();

      expect(service.readSync(), isNull);
    });
  });
}
