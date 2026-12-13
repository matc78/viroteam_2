import 'package:go_router/go_router.dart';

import 'package:viro_team_v2/config/routes/app_routes.dart';
import 'package:viro_team_v2/features/auth/screens/login_screen.dart';
import 'package:viro_team_v2/features/auth/screens/onboarding_entry_screen.dart';
import 'package:viro_team_v2/features/auth/screens/sign_up_screen.dart';
import 'package:viro_team_v2/features/club_setup/screens/club_setup_wizard_screen.dart';
import 'package:viro_team_v2/features/home/screens/home_member_screen.dart';
import 'package:viro_team_v2/features/join/screens/invitation_preview_screen.dart';
import 'package:viro_team_v2/features/join/screens/join_code_screen.dart';

/// Routes d'entrée de compte : accueil public, connexion, inscription,
/// parcours d'invitation, création de club et accueil membre.
List<GoRoute> authRoutes() {
  return [
    GoRoute(
      path: AppRoutes.entry,
      builder: (context, state) => const OnboardingEntryScreen(),
    ),
    GoRoute(
      path: AppRoutes.login,
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: AppRoutes.signup,
      builder: (_, state) => SignUpScreen(
        intentParam: state.uri.queryParameters['intent'],
        codeParam: state.uri.queryParameters['code'],
        completeParam: state.uri.queryParameters['complete'],
      ),
    ),
    GoRoute(
      path: AppRoutes.join,
      builder: (_, state) => JoinCodeScreen(
        initialCode: state.uri.queryParameters['code'],
      ),
    ),
    GoRoute(
      path: AppRoutes.joinPreview,
      builder: (context, state) => const InvitationPreviewScreen(),
    ),
    GoRoute(
      path: AppRoutes.clubSetup,
      builder: (context, state) => const ClubSetupWizardScreen(),
    ),
    GoRoute(
      path: AppRoutes.home,
      builder: (context, state) => const HomeMemberScreen(),
    ),
  ];
}
