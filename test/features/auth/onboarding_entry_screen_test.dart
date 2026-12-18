import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/auth/providers/sign_in_hint_provider.dart';
import 'package:viro_team_v2/features/auth/screens/onboarding_entry_screen.dart';
import 'package:viro_team_v2/features/auth/widgets/auth_social_buttons.dart';
import 'package:viro_team_v2/models/sign_in_hint.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/services/sign_in_hint_service.dart';

void main() {
  late ProviderContainer container;

  /// Bienvenue déconnecté, avec [hint] comme souvenir de connexion.
  Future<void> pumpEntry(WidgetTester tester, SignInHint? hint) async {
    tester.view.physicalSize = const Size(1080, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final service = SignInHintService(preferences: preferences);
    if (hint != null) await service.write(hint);
    container = ProviderContainer(
      overrides: [
        signInHintServiceProvider.overrideWithValue(service),
        authStateProvider.overrideWith((ref) => Stream.value(null)),
        viroUserProvider.overrideWith((ref) => Stream.value(null)),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: ViroTheme.light,
          home: const OnboardingEntryScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('sans souvenir : « Se connecter » est un vrai bouton',
      (tester) async {
    await pumpEntry(tester, null);

    expect(find.text(AppCopy.auth.welcomeBackTitle), findsNothing);
    expect(
      find.widgetWithText(OutlinedButton, AppCopy.auth.signInAction),
      findsOneWidget,
    );
  });

  testWidgets('souvenir Google : carte, e-mail masqué et bouton Google',
      (tester) async {
    await pumpEntry(
      tester,
      const SignInHint(
        method: SignInMethod.google,
        email: 'chiloudu78@gmail.com',
      ),
    );

    expect(find.text(AppCopy.auth.welcomeBackTitle), findsOneWidget);
    expect(find.text('ch•••@gmail.com'), findsOneWidget);
    expect(find.byType(GoogleSignInButton), findsOneWidget);
    expect(find.text(AppCopy.auth.hasInviteCode), findsOneWidget);
  });

  testWidgets('souvenir e-mail : bouton de connexion par e-mail',
      (tester) async {
    await pumpEntry(
      tester,
      const SignInHint(method: SignInMethod.password, email: 'a.b@x.fr'),
    );

    expect(find.text(AppCopy.auth.welcomeBackEmailAction), findsOneWidget);
  });

  testWidgets('souvenir Apple hors appareil Apple : repli sur l’e-mail',
      (tester) async {
    await pumpEntry(
      tester,
      const SignInHint(method: SignInMethod.apple, email: 'a@b.fr'),
    );

    expect(find.byType(AppleSignInButton), findsNothing);
    expect(find.text(AppCopy.auth.welcomeBackEmailAction), findsOneWidget);
  });

  testWidgets('« Ce n’est pas toi ? » oublie le souvenir', (tester) async {
    await pumpEntry(
      tester,
      const SignInHint(method: SignInMethod.google, email: 'a@b.fr'),
    );

    await tester.tap(find.text(AppCopy.auth.welcomeBackNotYou));
    await tester.pumpAndSettle();

    expect(container.read(signInHintProvider), isNull);
    expect(find.text(AppCopy.auth.welcomeBackTitle), findsNothing);
  });
}
