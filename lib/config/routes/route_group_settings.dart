import 'package:go_router/go_router.dart';

import 'package:viro_team_v2/config/routes/app_routes.dart';
import 'package:viro_team_v2/features/settings/screens/account_settings_screen.dart';
import 'package:viro_team_v2/features/settings/screens/appearance_settings_screen.dart';
import 'package:viro_team_v2/features/settings/screens/delete_account_screen.dart';
import 'package:viro_team_v2/features/settings/screens/notification_settings_screen.dart';
import 'package:viro_team_v2/features/settings/screens/privacy_settings_screen.dart';
import 'package:viro_team_v2/features/settings/screens/user_settings_screen.dart';

/// Routes de réglages du compte : paramètres utilisateur et sous-écrans
/// (compte, suppression, notifications, apparence, confidentialité).
List<GoRoute> settingsRoutes() {
  return [
    GoRoute(
      path: AppRoutes.userSettings,
      builder: (context, state) => const UserSettingsScreen(),
    ),
    GoRoute(
      path: AppRoutes.settingsAccount,
      builder: (context, state) => const AccountSettingsScreen(),
    ),
    GoRoute(
      path: AppRoutes.settingsDeleteAccount,
      builder: (context, state) => const DeleteAccountScreen(),
    ),
    GoRoute(
      path: AppRoutes.settingsNotifications,
      builder: (context, state) => const NotificationSettingsScreen(),
    ),
    GoRoute(
      path: AppRoutes.settingsAppearance,
      builder: (context, state) => const AppearanceSettingsScreen(),
    ),
    GoRoute(
      path: AppRoutes.settingsPrivacy,
      builder: (context, state) => const PrivacySettingsScreen(),
    ),
    GoRoute(
      path: AppRoutes.profile,
      redirect: (context, state) => AppRoutes.userSettings,
    ),
  ];
}
