import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/features/auth/screens/login_screen.dart';
import 'package:viro_team_v2/models/sign_in_hint.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/services/sign_in_hint_service.dart';

void main() {
  Future<void> pumpLogin(WidgetTester tester, SignInHint hint) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final service = SignInHintService(preferences: preferences);
    await service.write(hint);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [signInHintServiceProvider.overrideWithValue(service)],
        child: MaterialApp.router(
          theme: ViroTheme.light,
          routerConfig: GoRouter(
            routes: [GoRoute(path: '/', builder: (_, _) => const LoginScreen())],
          ),
        ),
      ),
    );
    await tester.pump();
  }

  String emailFieldText(WidgetTester tester) =>
      tester.widget<TextFormField>(find.byType(TextFormField).first)
          .controller!
          .text;

  testWidgets('souvenir e-mail : le champ e-mail est prérempli',
      (tester) async {
    await pumpLogin(
      tester,
      const SignInHint(method: SignInMethod.password, email: 'a.b@x.fr'),
    );

    expect(emailFieldText(tester), 'a.b@x.fr');
  });

  testWidgets('souvenir Google : le champ e-mail reste vide', (tester) async {
    await pumpLogin(
      tester,
      const SignInHint(method: SignInMethod.google, email: 'a.b@x.fr'),
    );

    expect(emailFieldText(tester), isEmpty);
  });
}
