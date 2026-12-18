import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/auth/providers/sign_in_hint_provider.dart';
import 'package:viro_team_v2/models/sign_in_hint.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/services/sign_in_hint_service.dart';

class _FakeUserInfo extends Fake implements UserInfo {
  _FakeUserInfo(this.providerId);

  @override
  final String providerId;
}

class _FakeUser extends Fake implements User {
  _FakeUser({required this.email, required List<String> providers})
      : providerData = providers.map(_FakeUserInfo.new).toList();

  @override
  final String? email;

  @override
  final List<UserInfo> providerData;
}

void main() {
  late SharedPreferences preferences;
  late StreamController<User?> authController;

  Future<ProviderContainer> makeContainer() async {
    final container = ProviderContainer(
      overrides: [
        signInHintServiceProvider.overrideWithValue(
          SignInHintService(preferences: preferences),
        ),
        authStateProvider.overrideWith((ref) => authController.stream),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Future<void> emit(User? user) async {
    authController.add(user);
    await Future<void>.delayed(const Duration(milliseconds: 1));
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    authController = StreamController<User?>();
    addTearDown(() => unawaited(authController.close()));
  });

  const google = SignInHint(method: SignInMethod.google, email: 'a@b.fr');

  test('état initial = souvenir déjà enregistré', () async {
    await SignInHintService(preferences: preferences).write(google);
    final container = await makeContainer();

    expect(container.read(signInHintProvider), google);
  });

  test('remember puis forget mettent à jour état et stockage', () async {
    final container = await makeContainer();
    final notifier = container.read(signInHintProvider.notifier);

    notifier.remember(google);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(signInHintProvider), google);
    expect(SignInHintService(preferences: preferences).readSync(), google);

    notifier.forget();
    await Future<void>.delayed(Duration.zero);
    expect(container.read(signInHintProvider), isNull);
    expect(SignInHintService(preferences: preferences).readSync(), isNull);
  });

  test('la synchro retient la session ouverte, puis le compte suivant',
      () async {
    final container = await makeContainer();
    // Comme ViroApp : la synchro reste écoutée.
    container.listen(signInHintSyncProvider, (_, _) {});

    await emit(_FakeUser(email: 'a@b.fr', providers: ['google.com']));
    expect(container.read(signInHintProvider), google);

    await emit(_FakeUser(email: 'c@d.fr', providers: ['password']));
    expect(
      container.read(signInHintProvider),
      const SignInHint(method: SignInMethod.password, email: 'c@d.fr'),
    );
  });

  test('une déconnexion n’efface pas le souvenir', () async {
    final container = await makeContainer();
    // Comme ViroApp : la synchro reste écoutée.
    container.listen(signInHintSyncProvider, (_, _) {});

    await emit(_FakeUser(email: 'a@b.fr', providers: ['google.com']));
    await emit(null);

    expect(container.read(signInHintProvider), google);
  });
}
