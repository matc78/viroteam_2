import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/widgets/common/viro_empty_error_state.dart';
import 'package:viro_team_v2/widgets/common/viro_scaffold.dart';

/// Fiche ou rubrique inconnue, ou masquée pour ces clubs : retour au mode
/// d'emploi.
class ManualNotFound extends StatelessWidget {
  const ManualNotFound({super.key});

  @override
  Widget build(BuildContext context) {
    return ViroScaffold(
      fallbackRoute: AppRoutes.manual,
      appBar: ViroAppBar(
        fallbackRoute: AppRoutes.manual,
        title: Text(AppCopy.manual.title),
      ),
      body: ViroEmptyState(
        icon: ViroIcons.library,
        message: AppCopy.manual.notFound,
        actionLabel: AppCopy.manual.backToManual,
        onAction: () => context.go(AppRoutes.manual),
      ),
    );
  }
}
