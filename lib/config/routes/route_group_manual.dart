import 'package:go_router/go_router.dart';
import 'package:viro_team_v2/config/routes/app_routes.dart';
import 'package:viro_team_v2/features/manual/screens/manual_category_screen.dart';
import 'package:viro_team_v2/features/manual/screens/manual_entry_screen.dart';
import 'package:viro_team_v2/features/manual/screens/manual_releases_screen.dart';
import 'package:viro_team_v2/features/manual/screens/manual_screen.dart';
import 'package:viro_team_v2/features/manual/widgets/manual_guard.dart';

/// Routes du mode d'emploi, commun à tous les clubs du compte : page,
/// rubrique, fiche, nouveautés.
List<GoRoute> manualRoutes() {
  return [
    GoRoute(
      path: AppRoutes.manual,
      builder: (_, _) => const ManualGuard(child: ManualScreen()),
    ),
    GoRoute(
      path: AppRoutes.manualReleases,
      builder: (_, state) => ManualGuard(
        child: ManualReleasesScreen(
          version: state.uri.queryParameters['version'],
        ),
      ),
    ),
    GoRoute(
      path: AppRoutes.manualCategory,
      builder: (_, state) => ManualGuard(
        child: ManualCategoryScreen(
          categoryId: state.pathParameters['categoryId']!,
        ),
      ),
    ),
    GoRoute(
      path: AppRoutes.manualEntry,
      builder: (_, state) => ManualGuard(
        child: ManualEntryScreen(entryId: state.pathParameters['entryId']!),
      ),
    ),
  ];
}
