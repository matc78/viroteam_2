import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import 'package:viro_team_v2/config/routes/app_routes.dart';
import 'package:viro_team_v2/features/app_update/screens/app_update_required_screen.dart';
import 'package:viro_team_v2/features/auth/screens/auth_loading_screen.dart';
import 'package:viro_team_v2/features/auth/screens/startup_blocked_screen.dart';
import 'package:viro_team_v2/screens/dev/design_system_preview_screen.dart';

/// Routes « système » : chargement, démarrage bloqué, mise à jour
/// obligatoire, et aperçu du design system en debug.
List<GoRoute> coreRoutes() {
  return [
    GoRoute(
      path: AppRoutes.loading,
      builder: (context, state) => const AuthLoadingScreen(),
    ),
    GoRoute(
      path: AppRoutes.startupBlocked,
      builder: (context, state) => const StartupBlockedScreen(),
    ),
    GoRoute(
      path: AppRoutes.updateRequired,
      builder: (context, state) => const AppUpdateRequiredScreen(),
    ),
    if (kDebugMode)
      GoRoute(
        path: AppRoutes.designPreview,
        builder: (context, state) => const DesignSystemPreviewScreen(),
      ),
  ];
}
