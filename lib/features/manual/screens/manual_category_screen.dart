import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/manual/models/manual_entry.dart';
import 'package:viro_team_v2/features/manual/providers/manual_providers.dart';
import 'package:viro_team_v2/features/manual/widgets/manual_not_found.dart';
import 'package:viro_team_v2/widgets/common/viro_scaffold.dart';
import 'package:viro_team_v2/widgets/lists/manual_entry_list_tile.dart';

/// Fiches visibles d'une rubrique du mode d'emploi.
class ManualCategoryScreen extends ConsumerWidget {
  const ManualCategoryScreen({super.key, required this.categoryId});

  /// [ManualCategory.id], tel que lu dans l'URL.
  final String categoryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final category = ManualCategory.fromId(categoryId);
    final entries = [
      for (final entry in ref.watch(manualEntriesProvider))
        if (entry.category == category) entry,
    ];
    if (category == null || entries.isEmpty) {
      return const ManualNotFound();
    }
    return ViroScaffold(
      fallbackRoute: AppRoutes.manual,
      appBar: ViroAppBar(
        fallbackRoute: AppRoutes.manual,
        title: Text(AppCopy.manual.categoryName(category.id)),
      ),
      body: ListView.builder(
        padding: EdgeInsets.fromLTRB(
          ViroSpacing.screenHorizontal,
          ViroSpacing.screenVertical,
          ViroSpacing.screenHorizontal,
          MediaQuery.paddingOf(context).bottom + ViroSpacing.lg,
        ),
        itemCount: entries.length,
        itemBuilder: (_, index) => ManualEntryListTile(
          entry: entries[index],
          onTap: () => unawaited(
            context.push(AppRoutes.manualEntryPath(entries[index].id)),
          ),
        ),
      ),
    );
  }
}
