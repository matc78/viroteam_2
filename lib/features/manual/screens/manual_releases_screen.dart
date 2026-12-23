import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/models/app_release.dart';
import 'package:viro_team_v2/providers/app_releases_provider.dart';
import 'package:viro_team_v2/widgets/common/viro_empty_error_state.dart';
import 'package:viro_team_v2/widgets/common/viro_logo_loader.dart';
import 'package:viro_team_v2/widgets/common/viro_scaffold.dart';
import 'package:viro_team_v2/widgets/lists/app_release_list_tile.dart';

/// Page « Quoi de neuf » : nouveautés de chaque version, la plus récente
/// d'abord. L'ouvrir marque les nouveautés comme vues.
class ManualReleasesScreen extends ConsumerWidget {
  const ManualReleasesScreen({super.key, this.version});

  /// Version sur laquelle la page s'ouvre ; le haut de la page si absente ou
  /// inconnue.
  final String? version;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ViroScaffold(
      fallbackRoute: AppRoutes.manual,
      appBar: ViroAppBar(
        fallbackRoute: AppRoutes.manual,
        title: Text(AppCopy.manual.releasesTitle),
      ),
      body: ref
          .watch(appReleasesProvider)
          .when(
            data: (releases) =>
                _ReleaseList(releases: releases, initialVersion: version),
            loading: () => const Center(child: ViroLogoLoader()),
            error: (_, _) => ViroErrorState(
              message: AppCopy.manual.releasesError,
              onRetry: () => ref.invalidate(appReleasesProvider),
            ),
          ),
    );
  }
}

/// Toutes les versions, construites d'un coup : quelques dizaines de cartes de
/// texte, et il faut la position de [initialVersion] dès l'ouverture.
class _ReleaseList extends ConsumerStatefulWidget {
  const _ReleaseList({required this.releases, required this.initialVersion});

  final List<AppRelease> releases;
  final String? initialVersion;

  @override
  ConsumerState<_ReleaseList> createState() => _ReleaseListState();
}

class _ReleaseListState extends ConsumerState<_ReleaseList> {
  final _initialTile = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final latest = widget.releases.firstOrNull;
      if (latest != null) {
        unawaited(
          ref.read(seenReleaseProvider.notifier).markSeen(latest.version),
        );
      }
      final tile = _initialTile.currentContext;
      if (tile != null) unawaited(Scrollable.ensureVisible(tile));
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        ViroSpacing.screenHorizontal,
        ViroSpacing.screenVertical,
        ViroSpacing.screenHorizontal,
        MediaQuery.paddingOf(context).bottom + ViroSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final release in widget.releases)
            AppReleaseListTile(
              key: release.version == widget.initialVersion
                  ? _initialTile
                  : ValueKey(release.version),
              release: release,
            ),
        ],
      ),
    );
  }
}
