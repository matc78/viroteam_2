import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/manual/providers/manual_providers.dart';
import 'package:viro_team_v2/widgets/common/viro_empty_error_state.dart';
import 'package:viro_team_v2/widgets/common/viro_logo_loader.dart';
import 'package:viro_team_v2/widgets/common/viro_scaffold.dart';

/// Garde des écrans du mode d'emploi, communs à tous les clubs du compte :
/// ouverts à qui est admin ou coach dans au moins un club.
class ManualGuard extends ConsumerWidget {
  const ManualGuard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(manualLoadingProvider)) {
      return const ViroScaffold(body: Center(child: ViroLogoLoader()));
    }
    if (ref.watch(canOpenManualProvider)) return child;
    return ViroScaffold(
      fallbackRoute: AppRoutes.home,
      appBar: ViroAppBar(
        fallbackRoute: AppRoutes.home,
        title: Text(AppCopy.manual.title),
      ),
      body: ViroEmptyState(
        icon: ViroIcons.lock,
        message: AppCopy.manual.staffOnly,
        actionLabel: AppCopy.manual.backHome,
        onAction: () => context.go(AppRoutes.home),
      ),
    );
  }
}
