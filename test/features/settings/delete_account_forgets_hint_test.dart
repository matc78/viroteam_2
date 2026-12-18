import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/auth/providers/sign_in_hint_provider.dart';
import 'package:viro_team_v2/features/clubs/providers/user_clubs_provider.dart';
import 'package:viro_team_v2/features/settings/widgets/delete_account_form.dart';
import 'package:viro_team_v2/models/sign_in_hint.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/services/account_service.dart';
import 'package:viro_team_v2/services/sign_in_hint_service.dart';

class _FakeUserInfo extends Fake implements UserInfo {
  @override
  String get providerId => 'google.com';
}

class _FakeUser extends Fake implements User {
  @override
  List<UserInfo> get providerData => [_FakeUserInfo()];
}

/// Suppression qui, comme le routeur en vrai, démonte le formulaire avant
/// de rendre la main (fiche supprimée → redirection vers Bienvenue).
class _UnmountingAccountService extends Fake implements AccountService {
  _UnmountingAccountService(this.unmount);

  final VoidCallback unmount;
  final done = Completer<void>();

  @override
  Future<void> deleteAccount({String? currentPassword}) {
    unmount();
    return done.future;
  }
}

void main() {
  testWidgets(
      'la suppression oublie le souvenir même si le formulaire est démonté',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final hintService = SignInHintService(preferences: preferences);
    await hintService.write(
      const SignInHint(method: SignInMethod.google, email: 'a@b.fr'),
    );
    final showForm = ValueNotifier(true);
    final accountService = _UnmountingAccountService(() => showForm.value = false);
    final container = ProviderContainer(
      overrides: [
        signInHintServiceProvider.overrideWithValue(hintService),
        authStateProvider.overrideWith((ref) => Stream.value(_FakeUser())),
        userClubsProvider.overrideWith((ref) async => const []),
        accountServiceProvider.overrideWithValue(accountService),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: ViroTheme.light,
          routerConfig: GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => Scaffold(
                  body: SingleChildScrollView(
                    child: ValueListenableBuilder<bool>(
                      valueListenable: showForm,
                      builder: (_, visible, _) => visible
                          ? const DeleteAccountForm()
                          : const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextField).first,
      AppCopy.settings.deleteConfirmWord,
    );
    await tester.pump();
    final submit = find.text(AppCopy.settings.deleteAccountFinalAction);
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    // Le formulaire est démonté pendant que la suppression tourne encore.
    await tester.pump();
    expect(find.byType(DeleteAccountForm), findsNothing);
    accountService.done.complete();
    await tester.pumpAndSettle();

    expect(container.read(signInHintProvider), isNull);
    expect(hintService.readSync(), isNull);
  });
}
