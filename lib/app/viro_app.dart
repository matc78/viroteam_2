import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/config/deep_links.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/fees/providers/fee_providers.dart';
import 'package:viro_team_v2/features/settings/providers/haptics_enabled_provider.dart';
import 'package:viro_team_v2/features/settings/providers/theme_mode_provider.dart';
import 'package:viro_team_v2/providers/analytics_identity_provider.dart';
import 'package:viro_team_v2/features/auth/providers/sign_in_hint_provider.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/providers/usage_race_sync_provider.dart';
import 'package:viro_team_v2/features/guide/widgets/club_guide_host.dart';
import 'package:viro_team_v2/providers/usage_tracking_provider.dart';
import 'package:viro_team_v2/widgets/common/viro_keyboard_dismiss.dart';
import 'package:viro_team_v2/widgets/common/viro_scaffold.dart';

class ViroApp extends ConsumerStatefulWidget {
  const ViroApp({super.key});

  @override
  ConsumerState<ViroApp> createState() => _ViroAppState();
}

class _ViroAppState extends ConsumerState<ViroApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final router = ref.read(goRouterProvider);
      bindAppDeepLinks(ref: ref, router: router);
      final push = ref.read(pushNotificationServiceProvider);
      push.bindDeepLinkHandler(
        (uri) => handleDeepLinkUri(ref: ref, router: router, uri: uri),
      );
      push.bindCurrentPathResolver(
        () => router.routerDelegate.currentConfiguration.uri.path,
      );
      push.start();
    });
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(goRouterProvider);
    final feeDeadlineUrgent = ref.watch(feeDeadlineUrgentBackgroundProvider);
    final themeMode = ref.watch(themeModeProvider);
    // Initialise ViroHaptics.enabled avec le réglage enregistré et garde le
    // provider vivant, sans reconstruire l'app quand le réglage change.
    ref.listen(hapticsEnabledProvider, (_, _) {});
    ref.watch(analyticsIdentitySyncProvider);
    // Mesure d'usage du vestiaire : inactive sans opt-in du compte connecté.
    ref.watch(usageTrackingSyncProvider);
    // Course au plus accro : suit le consentement à la mesure d'audience.
    ref.watch(usageRaceConsentSyncProvider);
    // Souvenir de la dernière méthode de connexion (écran Bienvenue).
    ref.watch(signInHintSyncProvider);

    ref.listen(authStateProvider, (previous, next) {
      final user = next.value;
      final previousUid = previous?.value?.uid;
      if (user != null && user.uid != previousUid) {
        ref.read(pushNotificationServiceProvider).syncTokenAfterAuth();
      }
    });

    return MaterialApp.router(
      title: 'ViroTeam',
      debugShowCheckedModeBanner: false,
      theme: ViroTheme.light,
      darkTheme: ViroTheme.dark,
      themeMode: themeMode,
      locale: const Locale('fr', 'FR'),
      supportedLocales: const [Locale('fr', 'FR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
      builder: (context, child) {
        return FeeDeadlineBackground(
          active: feeDeadlineUrgent,
          child: ViroKeyboardDismiss(
            child: ClubGuideHost(child: child ?? const SizedBox.shrink()),
          ),
        );
      },
    );
  }
}
